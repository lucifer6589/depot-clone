# ActiveRecord Association Saving — Notes

Tested on **Rails 8.1.4.1** with the runnable lab:

```bash
RAILS_ENV=test bin/rails runner script/association_saving_lab.rb
```

The lab runs inside a transaction and rolls back at the end, so it does not change existing rows.

---

## 1. The mental model

Before thinking about options, ask **two questions**.

### Question 1: Which record holds the foreign key?

| Association on the model you are thinking about | Foreign key lives on | Who must be saved for the link to persist? |
|---|---|---|
| `belongs_to :author` | **this** record (`books.author_id`) | saving `book` writes the FK |
| `has_one :book` | the **other** record (`books.author_id`) | saving `author` must write/update `book` |
| `has_many :books` | the **other** records (`books.author_id`) | saving `author` must write/update `book`s |
| `has_and_belongs_to_many :books` | a **join table** | join row + both records |
| `has_many :authors, through: :books` | the **through model** (`books`) | saving the through model |

### Question 2: Is the related record new, dirty, clean, or marked for destruction?

Options answer these:

- `autosave:` — should saving this record also save the other side?
- `validate:` — should the parent validate associated children when saving?
- `dependent:` — what happens to children when the parent is **destroyed**?
- `inverse_of:` — do both sides point at the same Ruby object in memory?
- `accepts_nested_attributes_for` — parent save writes children from `*_attributes=` input.

---

## 2. The default saving rules

### 2.1 `belongs_to` (default)

The FK is on the record you are saving.

| Action | Default result |
|---|---|
| New valid parent + save child | Parent is saved first, then child; FK is set |
| Existing dirty parent + save child | Child is saved; **parent changes are NOT saved** |
| Existing clean parent + save child | Child is saved |
| Invalid new parent + valid child | **Parent is not saved, but child IS saved with FK = NULL** |
| Valid new parent + invalid child | Neither is saved |
| Save parent alone | Does not save/update the belongs_to record |

Example of the dangerous case:

```ruby
author = Author.new(name: nil)        # invalid (name required)
book = Book.new(title: "Child", author: author)
book.save                             # => true
author.persisted?                     # => false
book.persisted?                       # => true
book.author_id                        # => nil
book.errors.full_messages             # => []
```

This happens even when the `belongs_to` is required. Do not rely on the default `belongs_to` autosave to keep the parent consistent.

With `autosave: true`:

```ruby
class Book < ApplicationRecord
  belongs_to :author, autosave: true
end
```

| Action | Result |
|---|---|
| New valid parent + save child | Both saved |
| Existing dirty parent + save child | Parent updated (plus child saved) |
| Invalid new parent + save child | Child save fails; errors: `"Author name can't be blank"`; nothing saved |
| Existing invalid dirty parent + save child | Child save fails; parent DB row unchanged |

With `autosave: false`:

- The new parent is not saved by the child.
- The child can still save with a nil FK (if no validation/database constraint stops it).

**Rule:** default `belongs_to` is "save a new parent when needed", not "keep the parent synchronized". Use `autosave: true` if you want parent changes saved and parent validation failures to stop the child.

---

### 2.2 `has_many` / `has_one` (default)

The FK is on the child.

Default behavior when saving the **parent**:

| Child's state | Default (no autosave option) | `autosave: true` | `autosave: false` |
|---|---|---|---|
| New child in the association (`build`) | Saved | Saved | **Not saved** |
| Existing child with unsaved changes | **Not saved** | Saved | Not saved |
| Existing clean child | No write | No write | No write |

Important details:

- `has_many` default saves **new** children, not modifications to **existing** children.
- `has_one` follows the same rule for its single child.
- `autosave: true` saves already-persisted children that are dirty **and present in the association target**.
- A child created separately (`Book.create!(author: author)`) is not automatically in `author.books.target`. `author.save` will not see it as an autosave candidate unless it was loaded/added to the association.
- Validation is separate from `autosave`:
  - `validate` defaults to `true` for `has_one`/`has_many`.
  - Even with `autosave: false`, an invalid new child can still make the parent invalid (`"Books is invalid"`).
  - `validate: false` skips child validation in the parent save, but an invalid child still cannot insert; the parent may save and the child remains unsaved. Use deliberately.

Example:

```ruby
author = Author.create!(name: "Old")
book = author.books.create!(title: "Old title")

book.title = "New title"
author.name = "New name"
author.save!

Author.find(author.id).name   # => "New name"
Book.find(book.id).title      # => "Old title"  (child change not saved)
```

Fix with:

```ruby
has_many :books, autosave: true
```

or save the child explicitly / use `accepts_nested_attributes_for`.

---

### 2.3 New parent vs persisted parent (source-level shortcut)

For `has_many` / `has_one`, Rails selects association records like this:

- Parent is **new** → all records in the association target are candidates.
- Parent is **persisted** and `autosave` is not set → only **new** children are candidates.
- Parent is **persisted** and `autosave: true` → children that are new or changed are candidates.
- `autosave: false` → the save step does not insert/save children, but validation of new children may still run unless `validate: false`.

For `belongs_to`, Rails saves the associated record when:

- it is **new** (even with default autosave), or
- `autosave: true` and it has changes.

With `autosave: true`, a failed parent save aborts the child save and propagates the error. With default autosave, a failed parent save does **not** abort the child save.

---

## 3. Immediate writes: `build`, `create`, `<<`, assignment

These are the methods that confuse people most. Think: **does this method call save right now?**

| Operation | Immediate DB write? | Result |
|---|---|---|
| `author.books.build(...)` | No | New child in memory, not persisted |
| `author.books.create(...)` on persisted parent | **Yes** | Child INSERT immediately |
| `author.books.create(...)` on NEW parent | Raises `ActiveRecord::RecordNotSaved` | "You cannot call create unless the parent is saved" |
| `author.books << child` on persisted parent | **Yes** | Child INSERT immediately, FK set |
| `author.books << child` on new parent | No | Nothing persisted; `author.save` later saves both |
| `author.books = [new_child]` on persisted parent | **Yes** | New child INSERT; removed old children are nullified (default) |
| `author.book = new_child` (`has_one`) on persisted parent | **Yes** | New child saved; old child FK nullified (default) |
| `author.books.delete(child)` | **Yes** (UPDATE) | Child remains, FK set to NULL |
| `author.books.destroy(child)` | **Yes** (DELETE) | Child destroyed |
| `author.build_book(...)` | No | New child in memory |
| `author.create_book!(...)` | **Yes** | Child saved immediately |

Lab results:

```text
3.4 author.books = [new_book] on persisted parent
    SQL: UPDATE books | INSERT INTO books
    new_book.persisted = true
    old_book row: ["old", nil]        # old child kept, FK nullified

3.5 author.book = new_book on persisted parent
    SQL: UPDATE books | INSERT INTO books
    old_book row: ["old", nil]

3.6 delete vs destroy
    delete  => UPDATE books (author_id => NULL), row still exists
    destroy => DELETE FROM books, row gone
```

**Rule of thumb:** `build` is memory only; `create`, `<<` on a persisted owner, and collection assignment write immediately; `<<` on a new owner defers until parent save.

---

## 4. `inverse_of`

`inverse_of` does not change SQL by itself. It makes both sides of an association point to the **same Ruby object** in memory.

```ruby
class Author < ApplicationRecord
  has_many :books, inverse_of: :author
end

class Book < ApplicationRecord
  belongs_to :author, inverse_of: :books
  validates :author, presence: true
end

author = Author.new(name: "A")
book = author.books.build(title: "T")
book.author.equal?(author)   # => true with inverse_of; nil without it
book.valid?                  # => true with inverse_of; false without it
```

Without `inverse_of`, a child built through `author.books.build` does not know its parent until saved/reloaded. This can cause:

- validation failures (`"Author can't be blank"`),
- duplicate in-memory objects,
- stale data between the two sides.

`inverse_of` is especially useful with:

- two-way validations,
- nested attributes,
- checking `author` inside child validations/callbacks before save.

---

## 5. `dependent:` (destroy side, not save side)

`dependent` runs when the **parent is destroyed**, not when the parent is saved.

| Option | What happens to children | Callbacks on children? | SQL from lab |
|---|---|---|---|
| `dependent: :destroy` | Each child destroyed | **Yes** (`before_destroy` ran) | `DELETE FROM books` per child, then parent |
| `dependent: :delete_all` | Direct bulk DELETE | **No** | `DELETE FROM books`, then parent |
| `dependent: :nullify` | Children kept, FK set NULL | No destroy callbacks | `UPDATE books`, then parent |
| `dependent: :restrict_with_error` | Parent destroy returns `false`, error on parent | No | No writes |
| `dependent: :restrict_with_exception` | Raises `ActiveRecord::DeleteRestrictionError` | No | No writes |

Lab output example:

```text
dependent: :destroy
  SQL writes: DELETE FROM books | DELETE FROM books | DELETE FROM authors
  before_destroy callbacks=["child-0", "child-1"]

dependent: :delete_all
  SQL writes: DELETE FROM books | DELETE FROM authors
  before_destroy callbacks=[]

dependent: :nullify
  SQL writes: UPDATE books | DELETE FROM authors
  children still present
  their author_id values=[nil, nil]

dependent: :restrict_with_error
  parent.destroy => false
  parent.errors.full_messages => ["Cannot delete record because dependent books exist"]
```

Notes:

- `dependent` is not a save option.
- `:delete_all` is faster but skips child callbacks and nested dependent associations.
- `:destroy` runs callbacks and nested dependent associations; slower but safer if callbacks/files/jobs depend on it.
- `dependent: :destroy_async` enqueues destruction in a background job (when ActiveJob is available).
- Database-level `ON DELETE` constraints are separate from Rails `dependent`; in production, use the database to enforce integrity as well.

---

## 6. `accepts_nested_attributes_for`

This turns form params like `children_attributes` into child creates/updates/destroys during parent save.

```ruby
class Category < ApplicationRecord
  has_many :children, class_name: "Category", foreign_key: :parent_id
  accepts_nested_attributes_for :children, allow_destroy: true, reject_if: :all_blank
end
```

Lab result:

```ruby
parent = Category.new(name: "nested-parent")
parent.children_attributes = [{ name: "nested-child" }]
parent.children.first.persisted?   # => false (before save)
parent.save
parent.children.first.persisted?   # => true
```

- Nested attributes enable autosave/validation for the nested association.
- `_destroy: "1"` (with `allow_destroy: true`) destroys the child when parent is saved.
- `reject_if:` skips blank rows.
- It is the usual tool for multi-model forms (complex forms), not a replacement for normal association saving rules.

---

## 7. HABTM and `has_many :through`

### `has_and_belongs_to_many`

```ruby
class Order < ApplicationRecord
  has_and_belongs_to_many :books, join_table: "books_orders"
end
```

Lab behavior:

| Operation | Immediate writes? |
|---|---|
| Persisted order `order.books << new_book` | **Yes**: book INSERT + join INSERT |
| New order `order.books << new_book` | No write; both stay new in memory |
| Then `order.save!` | Saves order + book + join row |
| Persisted order `order.books = [existing, draft]` | New draft and join saved immediately |

### `has_many :through`

```ruby
class Supplier < ApplicationRecord
  has_many :books
  has_many :authors, through: :books
end
```

`supplier.authors << author` writes a **through model** row (`books` in this example). Lab showed:

```text
supplier.authors << author
SQL: INSERT INTO books
through rows before=0 after=1
created through row (title, author_id)=[[nil, 79]]
```

The through model's own validations and callbacks matter. A through association is not just a read-only view; certain writes go through the join model.

---

## 8. `optional:` and `belongs_to` validation

```ruby
belongs_to :author                      # required by default
belongs_to :author, optional: true      # may be nil
```

- `optional: true` adds no presence validation for the association.
- `optional: false` (default) adds presence validation on the child for the association.
- `optional` does **not** by itself make an invalid parent save atomically.
- In the lab, even a required `belongs_to` child saved with `author_id = nil` when the new parent failed validation and `autosave: true` was not used.
- For database integrity, add a NOT NULL/foreign-key constraint if the relationship must always exist. Model validations alone can be bypassed by autosave edge cases and direct SQL.

---

## 9. Quick decision tree

```text
You call save on a record R.

Where is the FK?
├─ On R (R belongs_to parent)
│  ├─ parent is new?
│  │  ├─ default: parent saved first if valid;
│  │  │           if invalid, R may still save with nil FK (danger)
│  │  └─ autosave: true: parent failure stops R
│  ├─ parent is persisted and dirty?
│  │  ├─ default: parent NOT updated
│  │  └─ autosave: true: parent updated
│  └─ autosave: false: parent not saved by R
│
└─ On the other models (R has_one / has_many children)
   ├─ R is new: children in target validated/saved (unless autosave: false)
   ├─ R is persisted:
   │  ├─ new children: saved by default
   │  ├─ dirty existing children: NOT saved by default
   │  ├─ autosave: true: dirty/new children saved
   │  └─ autosave: false: no child saves
   └─ validate: false skips child validation, but invalid children still won't insert
```

Immediate-write cheatsheet:

```text
build / new                  → memory only
create / create!             → saves child now (parent must already be persisted)
collection << child          → saves child now if owner persisted; otherwise deferred
collection = [...]            → saves new + nullifies removed (owner persisted)
delete(child)                → UPDATE FK to NULL
destroy(child)               → DELETE child
dependent: :destroy          → runs child callbacks on parent destroy
dependent: :delete_all       → bulk DELETE, skips callbacks
dependent: :nullify          → UPDATE FK to NULL
```

---

## 10. Interview-style checks

**Q: I change `book.title` and call `author.save`. Is `book` saved?**
No, not by default. `has_many` default saves new children only. Add `autosave: true` or save the child.

**Q: I build a new child with `author.books.build` and call `author.save`. Is it saved?**
Yes, for default `has_many` (as long as valid and `autosave` is not `false`). For a new parent, both parent and child are saved.

**Q: I assign a new parent to a child and save the child. What happens to the new parent?**
Default `belongs_to` saves a new parent first (so the child can get its FK). But if the parent is invalid, the default does not stop the child from saving with a nil FK. Use `autosave: true` for validation propagation.

**Q: What is the difference between `autosave: false` and `validate: false`?**
`autosave: false` controls whether associated records are saved when the parent is saved. `validate: false` controls whether associated records are validated as part of the parent's validation. They are independent; `autosave: false` alone still validates new children by default.

**Q: Does `build` vs `create` matter?**
Yes. `build` is memory only. `create` saves immediately (and requires the parent to be persisted). `<<` saves immediately on a persisted parent but defers on a new parent.

**Q: What does `inverse_of` change?**
Mainly in-memory object identity and validation behavior. It makes `author.books.build.author` return the same `author` object before saving. It does not change SQL or autosave rules.

**Q: What does `dependent: :destroy` vs `:delete_all` do?**
Both remove children when the parent is destroyed, but `:destroy` runs child callbacks and nested dependent logic; `:delete_all` issues direct SQL and skips callbacks.

**Q: What happens with `has_many :through` when I append a source record?**
Rails creates/saves the through model record (the join model). Its validations and callbacks apply.

---

## 11. Practical guidelines

1. For parent → child saves, decide explicitly:
   - New children only (default), or
   - New + changed existing children (`autosave: true`).
2. For child → parent:
   - Use `autosave: true` if parent validation/changes must be saved and failures must block the child.
   - Add DB foreign-key constraints to prevent orphan children with nil FKs.
3. Do not use `dependent` for saving; it is for destroying.
4. Use `inverse_of` when both sides are used in validations or before save.
5. Prefer `create` / `<<` consciously; they write immediately when the owner is persisted.
6. `accepts_nested_attributes_for` is the Rails tool for form-driven child writes.
7. Validate with a lab or console when unsure; associations have special cases.

---

## Lab coverage index

`script/association_saving_lab.rb` covers:

- Part 1: `belongs_to` defaults, dirty parent, `autosave: true`, invalid parent/child cases
- Part 2: `has_many` / `has_one` defaults, dirty existing children, `autosave: true/false`, `validate: false`, invalid children
- Part 3: `build`, `create`, `<<`, collection/has_one assignment, `delete` vs `destroy`
- Part 4: `inverse_of` with and without
- Part 5: HABTM and `has_many :through`
- Part 6: `dependent: :destroy`, `:delete_all`, `:nullify`, `:restrict_with_error`, `:restrict_with_exception`
- Part 7: `accepts_nested_attributes_for` create/update/destroy
