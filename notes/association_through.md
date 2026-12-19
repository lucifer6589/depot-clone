# How does Rails get from a customer to books?

Run these from the project root with the test schema loaded. Compare the SQL under
`Customer#reviewed_books` and `ThroughLab::Reader#picks` in each run.

```bash
RAILS_ENV=test bin/rails runner script/association_through_lab.rb
LAB_CUSTOM_TABLE=1 RAILS_ENV=test bin/rails runner script/association_through_lab.rb
```

The script rolls back its rows. PostgreSQL sequences can still advance. The
second run copies the three reviews into a temporary table called `reading_log`.
The real `reviews` table stays in place. Use separate runs because Rails can
reuse a previously prepared association query if you switch tables mid-session.

## 1. Start with one customer and follow the methods

Imagine Mina has customer ID 7 and these rows in `reviews`.

| id | customer_id | book_id |
|---|---|---|
| 21 | 7 | 12 |
| 22 | 7 | 12 |
| 23 | 7 | 15 |

How would you get the books by hand? In the console, for a customer with reviews,
you could write the following.

```ruby
mina = Customer.joins(:reviews).first
mina.reviews.map { |review| review.book }
```

Read the two method calls out loud. **Whose method is each one?**

* `mina.reviews` uses `Customer.has_many :reviews`. This is the first step, so write `through: :reviews` on Customer.
* `review.book` uses `Review.belongs_to :book`. This is the second step, so write `source: :book` on Customer.

```ruby
# app/models/customer.rb
has_many :reviews
has_many :books, through: :reviews
has_many :reviewed_books, through: :reviews, source: :book
```

For `books`, Rails looks for `book` or `books` on Review and finds `book`.
For `reviewed_books`, it would look for `reviewed_book` or `reviewed_books`.
Neither exists. Giving it `source: :book` supplies the missing method name.
Review also has `belongs_to :customer`, so the second step really is a choice.

The loop can fetch each book separately. Loading `mina.reviewed_books` uses one join.
Here is the query with the example IDs and simplified quoting.

```sql
SELECT books.*
FROM books
INNER JOIN reviews ON books.id = reviews.book_id
WHERE reviews.customer_id = 7
```

The WHERE clause selects Mina's reviews. The ON clause matches each review to
its book. Rails already knows Mina's ID, so it can skip joining customers.
Book 12 matches twice. Try `mina.reviewed_books.distinct.to_sql` and look for
`SELECT DISTINCT`. Neither association filters by review state.

## 2. Change every Ruby name and predict the SQL

The lab defines a second set of models inside ThroughLab. Here is the path
with the namespace omitted from the diagram.

```text
Customer --reviews--> Review   --book--> Book      customer.reviewed_books
Reader   --ratings--> Feedback --work--> Volume    reader.picks
```

```ruby
# Reader
self.table_name = "customers"
has_many :ratings, class_name: "ThroughLab::Feedback", foreign_key: :customer_id
has_many :picks, through: :ratings, source: :work

# Feedback
self.table_name = "reviews"
belongs_to :work, class_name: "ThroughLab::Volume", foreign_key: :book_id

# Volume
self.table_name = "books"
```

| If you change this | Update this part | What Rails would otherwise try |
|---|---|---|
| Reader's method from ratings to opinions | Rename the direct association and use `through: :opinions` | Look for ratings on Reader |
| Feedback's method from work to item | Rename the belongs_to and use `source: :item` | Look for work on Feedback |
| Ruby class behind work | Set `class_name` on belongs_to to the new class | Without an override, infer Work |
| Physical table for Feedback | Set `Feedback.table_name` via `self.table_name` in the class | Infer a table from Feedback |
| Column storing the reader ID | Set `foreign_key` on Reader's has_many | Infer reader_id from the owner class |
| Column storing the volume ID | Set `foreign_key` on Feedback's belongs_to | Infer work_id from the association name |

Both foreign keys live on the middle table here. The first run returns the
same IDs and SQL for both paths, but `reader.picks` builds Volume objects.
Those objects have Volume's methods and validations. For example, Book's
`writer` association is absent on Volume.

In the second run only Feedback switches tables. The SQL now says
`INNER JOIN reading_log ON books.id = reading_log.book_id` and
`WHERE reading_log.customer_id = ...`. The Ruby path stays exactly the same.
Setting `self.table_name` tells Rails where to query. A permanent rename
would separately require a migration and updating every model using that table.

## 3. Debug the three intentional failures

In the script, find Puzzle. For each line, stop at the first missing method.

1. `through: :reviews` fails on Puzzle. It inherits `ratings` from Reader. A table called reviews cannot supply the missing method.
2. `through: :ratings, source: :book` gets to Feedback. Feedback exposes `work`, even though the column is called book_id.
3. Omitting source makes Rails guess from `mistake_three`. Use `source: :work` to finish the path.

The lab expects these errors. To try a fix, add a working association on Reader
and a matching `show(reader, :your_method, ids)` beside the other checks.

## 4. Try the same idea on Author

In a fresh Rails console with at least one author, define this shortcut for the session.

```ruby
Author.has_many :reader_comments, through: :books, source: :reviews
Author.first!.reader_comments.to_sql
```

Here the second step is `book.reviews`, so source is plural. It follows the
actual method name. To inspect the path without any data, run these lines.

```ruby
path = Author.reflect_on_association(:reader_comments)
path.through_reflection.name # => :books
path.source_reflection.name  # => :reviews
path.klass                   # => Review
```
