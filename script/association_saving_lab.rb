# frozen_string_literal: true

# Association saving behavior lab (Rails 8.1)
#
# Run with:
#   RAILS_ENV=test bin/rails runner script/association_saving_lab.rb
#
# Or in rails console:
#   load Rails.root.join("script/association_saving_lab.rb")
#
# Everything happens inside a transaction that is rolled back at the end, so
# the existing authors/books/categories/orders rows are left untouched.
#
# It uses its own small model classes (pointing at the existing tables) so the
# app's real models and validations do not change the results.

require "securerandom"

module AssociationSavingLab
  TABLES = %w[authors books categories orders books_orders suppliers].freeze
  DESTROYED_TITLES = []

  # ----- belongs_to test models -------------------------------------------
  class Author < ApplicationRecord
    self.table_name = "authors"
    validates :name, presence: true
  end

  # Default belongs_to (required unless optional: true).
  class BookDefault < ApplicationRecord
    self.table_name = "books"
    belongs_to :author, class_name: "AssociationSavingLab::Author"
    validates :title, presence: true
  end

  # belongs_to with autosave: true.
  class BookAuto < ApplicationRecord
    self.table_name = "books"
    belongs_to :author, class_name: "AssociationSavingLab::Author", autosave: true
    validates :title, presence: true
  end

  # ----- has_many / has_one test models -----------------------------------
  class BookChild < ApplicationRecord
    self.table_name = "books"
    belongs_to :author, class_name: "AssociationSavingLab::Author", optional: true
    validates :title, presence: true
  end

  class AuthorMany < ApplicationRecord
    self.table_name = "authors"
    validates :name, presence: true
    has_many :books, class_name: "AssociationSavingLab::BookChild", foreign_key: :author_id
  end

  class AuthorManyAuto < ApplicationRecord
    self.table_name = "authors"
    validates :name, presence: true
    has_many :books, class_name: "AssociationSavingLab::BookChild", foreign_key: :author_id,
      autosave: true
  end

  class AuthorManyAutosaveOff < ApplicationRecord
    self.table_name = "authors"
    validates :name, presence: true
    has_many :books, class_name: "AssociationSavingLab::BookChild", foreign_key: :author_id,
      autosave: false
  end

  class AuthorManyValidateOff < ApplicationRecord
    self.table_name = "authors"
    validates :name, presence: true
    has_many :books, class_name: "AssociationSavingLab::BookChild", foreign_key: :author_id,
      validate: false
  end

  class AuthorOne < ApplicationRecord
    self.table_name = "authors"
    validates :name, presence: true
    has_one :book, class_name: "AssociationSavingLab::BookChild", foreign_key: :author_id
  end

  class AuthorOneAuto < ApplicationRecord
    self.table_name = "authors"
    validates :name, presence: true
    has_one :book, class_name: "AssociationSavingLab::BookChild", foreign_key: :author_id,
      autosave: true
  end

  # ----- inverse_of test models --------------------------------------------
  class AuthorInverse < ApplicationRecord
    self.table_name = "authors"
    validates :name, presence: true
    has_many :books, class_name: "AssociationSavingLab::BookInverse", foreign_key: :author_id,
      inverse_of: :author
  end

  class BookInverse < ApplicationRecord
    self.table_name = "books"
    belongs_to :author, class_name: "AssociationSavingLab::AuthorInverse", inverse_of: :books
    validates :author, presence: true
    validates :title, presence: true
  end

  class AuthorNoInverse < ApplicationRecord
    self.table_name = "authors"
    validates :name, presence: true
    has_many :books, class_name: "AssociationSavingLab::BookNoInverse", foreign_key: :author_id
  end

  class BookNoInverse < ApplicationRecord
    self.table_name = "books"
    belongs_to :author, class_name: "AssociationSavingLab::AuthorNoInverse", optional: true
    validates :author, presence: true
    validates :title, presence: true
  end

  # ----- collection mutation / HABTM / through ------------------------------
  class AuthorCollection < ApplicationRecord
    self.table_name = "authors"
    validates :name, presence: true
    has_many :books, class_name: "AssociationSavingLab::BookChild", foreign_key: :author_id
  end

  class Order < ApplicationRecord
    self.table_name = "orders"
    has_and_belongs_to_many :books, class_name: "AssociationSavingLab::BookChild",
      join_table: "books_orders", foreign_key: :order_id, association_foreign_key: :book_id
  end

  class Supplier < ApplicationRecord
    self.table_name = "suppliers"
    has_many :books, class_name: "AssociationSavingLab::BookThrough", foreign_key: :supplier_id
    has_many :authors, through: :books, source: :author
  end

  class BookThrough < ApplicationRecord
    self.table_name = "books"
    belongs_to :supplier, class_name: "AssociationSavingLab::Supplier", optional: true
    belongs_to :author, class_name: "AssociationSavingLab::Author", optional: true
  end

  # ----- dependent test models ---------------------------------------------
  class DependentChild < ApplicationRecord
    self.table_name = "books"
    before_destroy { AssociationSavingLab::DESTROYED_TITLES << title }
  end

  class ParentDestroy < ApplicationRecord
    self.table_name = "authors"
    has_many :books, class_name: "AssociationSavingLab::DependentChild", foreign_key: :author_id,
      dependent: :destroy
  end

  class ParentDeleteAll < ApplicationRecord
    self.table_name = "authors"
    has_many :books, class_name: "AssociationSavingLab::DependentChild", foreign_key: :author_id,
      dependent: :delete_all
  end

  class ParentNullify < ApplicationRecord
    self.table_name = "authors"
    has_many :books, class_name: "AssociationSavingLab::DependentChild", foreign_key: :author_id,
      dependent: :nullify
  end

  class ParentRestrictError < ApplicationRecord
    self.table_name = "authors"
    has_many :books, class_name: "AssociationSavingLab::DependentChild", foreign_key: :author_id,
      dependent: :restrict_with_error
  end

  class ParentRestrictException < ApplicationRecord
    self.table_name = "authors"
    has_many :books, class_name: "AssociationSavingLab::DependentChild", foreign_key: :author_id,
      dependent: :restrict_with_exception
  end

  # ----- accepts_nested_attributes_for test model --------------------------
  class CategoryNested < ApplicationRecord
    self.table_name = "categories"
    validates :name, presence: true
    has_many :children, class_name: "AssociationSavingLab::CategoryNested",
      foreign_key: :parent_id
    accepts_nested_attributes_for :children, allow_destroy: true
  end

  module_function

  def banner(title)
    puts "\n#{'=' * 78}"
    puts title
    puts "=" * 78
  end

  def case_title(title)
    puts "\n--- #{title} ---"
  end

  # Captures INSERT/UPDATE/DELETE statements during the block.
  def trace
    writes = []
    subscription = ActiveSupport::Notifications.subscribe("sql.active_record") do |*args|
      event = ActiveSupport::Notifications::Event.new(*args)
      next if event.payload[:name] == "SCHEMA"

      sql = event.payload[:sql]
      match = sql.match(/\A\s*(INSERT INTO|UPDATE|DELETE FROM)\s+"([^"]+)"/i)
      next unless match && TABLES.include?(match[2])

      writes << "#{match[1].upcase} #{match[2]}"
    end

    result = nil
    error = nil
    begin
      result = yield
    rescue StandardError => e
      error = e
    end

    [ result, writes, error ]
  ensure
    ActiveSupport::Notifications.unsubscribe(subscription) if subscription
  end

  def describe_result(result)
    case result
    when nil then "nil"
    when true, false then result.inspect
    when String, Symbol, Numeric then result.inspect
    when Array then "Array(size=#{result.size})"
    when ActiveRecord::Base
      result.persisted? ? "#{result.class.name}##{result.id} (persisted)" : "#{result.class.name} (new)"
    else
      if result.class.name.include?("Association")
        "collection (size=#{result.size})"
      else
        result.class.name
      end
    end
  end

  def show_saves(label, result, writes, error = nil)
    outcome = if error
      "raised #{error.class}: #{error.message}"
    else
      describe_result(result)
    end
    puts "  #{label} => #{outcome}"
    puts "  SQL writes: #{writes.empty? ? '(none)' : writes.join(' | ')}"
  end

  def state(label, record)
    puts "  #{label}: persisted=#{record.persisted?} id=#{record.id.inspect} " \
         "changed=#{record.changed?} errors=#{record.errors.full_messages.inspect}"
  end

  def db_book_title(id)
    BookChild.where(id: id).pick(:title)
  end

  def note(text)
    puts "  NOTE: #{text}"
  end

  def run!
    puts "Association saving lab (Rails #{Rails.version})"
    puts "Tables watched for writes: #{TABLES.join(', ')}"
    puts "All changes are rolled back at the end."

    ActiveRecord::Base.transaction do
      run_belongs_to
      run_has_many_has_one
      run_immediate_writes
      run_inverse_of
      run_habtm_and_through
      run_dependent
      run_nested_attributes

      raise ActiveRecord::Rollback
    end

    puts "\nRolled back. Existing data is unchanged."
  end

  # ------------------------------------------------------------------------
  def run_belongs_to
    banner "PART 1. belongs_to: the foreign key is on the record you save"

    case_title "1.1 New valid parent + save child (default belongs_to)"
    author = Author.new(name: "new-parent")
    book = BookDefault.new(title: "child", author: author)
    result, writes, error = trace { book.save }
    show_saves("book.save", result, writes, error)
    puts "  author persisted=#{author.persisted?} id=#{author.id.inspect}"
    puts "  book persisted=#{book.persisted?} author_id=#{book.author_id.inspect}"
    note "The new parent was saved first so the child could get author_id."

    case_title "1.2 Existing dirty parent + save child (default belongs_to)"
    author = Author.create!(name: "old-name")
    author.name = "dirty-name"
    book = BookDefault.new(title: "child", author: author)
    result, writes, error = trace { book.save }
    show_saves("book.save", result, writes, error)
    puts "  DB author.name=#{Author.where(id: author.id).pick(:name).inspect} " \
         "(in memory: #{author.name.inspect})"
    puts "  book persisted=#{book.persisted?} author_id=#{book.author_id.inspect}"
    note "Only NEW parents are saved by default. Dirty existing parents are not."

    case_title "1.3 Existing dirty parent + save child (autosave: true)"
    author = Author.create!(name: "old-name")
    author.name = "dirty-name"
    book = BookAuto.new(title: "child", author: author)
    result, writes, error = trace { book.save }
    show_saves("book.save", result, writes, error)
    puts "  DB author.name=#{Author.where(id: author.id).pick(:name).inspect}"
    note "autosave: true saves a changed parent too."

    case_title "1.4 INVALID new parent + valid child (default belongs_to)"
    author = Author.new(name: nil)
    book = BookDefault.new(title: "child", author: author)
    result, writes, error = trace { book.save }
    show_saves("book.save", result, writes, error)
    state("author", author)
    state("book", book)
    puts "  book author_id=#{book.author_id.inspect}"
    note "Danger: default belongs_to does not propagate parent failure to the child."

    case_title "1.5 INVALID new parent + valid child (autosave: true)"
    author = Author.new(name: nil)
    book = BookAuto.new(title: "child", author: author)
    result, writes, error = trace { book.save }
    show_saves("book.save", result, writes, error)
    state("author", author)
    state("book", book)
    puts "  book author_id=#{book.author_id.inspect}"
    note "With autosave: true, a parent validation failure stops the child too."

    case_title "1.6 Valid new parent + INVALID child (default belongs_to)"
    author = Author.new(name: "valid-parent")
    book = BookDefault.new(title: nil, author: author)
    result, writes, error = trace { book.save }
    show_saves("book.save", result, writes, error)
    state("author", author)
    state("book", book)
    note "When the child itself is invalid, the new parent is not saved either."

    case_title "1.7 Existing INVALID dirty parent + valid child (autosave: true)"
    author = Author.create!(name: "good-name")
    author.name = nil
    book = BookAuto.new(title: "child", author: author)
    result, writes, error = trace { book.save }
    show_saves("book.save", result, writes, error)
    state("book", book)
    puts "  DB author.name=#{Author.where(id: author.id).pick(:name).inspect}"
  end

  # ------------------------------------------------------------------------
  def run_has_many_has_one
    banner "PART 2. has_many / has_one: the foreign key is on the OTHER record"

    case_title "2.1 has_many: new parent + built child, save parent"
    author = AuthorMany.new(name: "new-parent")
    child = author.books.build(title: "child")
    puts "  before save: author.persisted=#{author.persisted?} child.persisted=#{child.persisted?}"
    result, writes, error = trace { author.save }
    show_saves("author.save", result, writes, error)
    puts "  after save: author.persisted=#{author.persisted?} child.persisted=#{child.persisted?} " \
         "child.id=#{child.id.inspect} child.author_id=#{child.author_id.inspect}"

    case_title "2.2 has_many: persisted parent + built new child, save parent"
    author = AuthorMany.create!(name: "saved-parent")
    child = author.books.build(title: "child")
    puts "  after build: child.persisted=#{child.persisted?} child.author_id=#{child.author_id.inspect}"
    result, writes, error = trace { author.save }
    show_saves("author.save", result, writes, error)
    puts "  after save: child.persisted=#{child.persisted?} child.id=#{child.id.inspect}"

    case_title "2.3 has_many: existing child dirtied + dirty parent, save parent (default)"
    author = AuthorMany.create!(name: "old-parent")
    child = author.books.create!(title: "old-child")
    child.title = "dirty-child"
    author.name = "dirty-parent"
    result, writes, error = trace { author.save }
    show_saves("author.save", result, writes, error)
    puts "  DB parent.name=#{AuthorMany.where(id: author.id).pick(:name).inspect}"
    puts "  DB child.title=#{db_book_title(child.id).inspect} (in memory: #{child.title.inspect})"
    note "Default has_many saves new children, not changes to existing children."

    case_title "2.4 has_many autosave: true: existing child dirtied, save parent"
    author = AuthorManyAuto.create!(name: "old-parent")
    child = author.books.create!(title: "old-child")
    child.title = "dirty-child"
    author.name = "dirty-parent"
    result, writes, error = trace { author.save }
    show_saves("author.save", result, writes, error)
    puts "  DB parent.name=#{AuthorManyAuto.where(id: author.id).pick(:name).inspect}"
    puts "  DB child.title=#{db_book_title(child.id).inspect}"

    case_title "2.5 has_many autosave: false: new child built, save parent"
    author = AuthorManyAutosaveOff.new(name: "new-parent")
    child = author.books.build(title: "child")
    result, writes, error = trace { author.save }
    show_saves("author.save", result, writes, error)
    puts "  author.persisted=#{author.persisted?}"
    puts "  child.persisted=#{child.persisted?} author_id=#{child.author_id.inspect}"
    note "autosave: false stops new children from being saved."

    case_title "2.6 has_many default: invalid new child, save parent"
    author = AuthorMany.new(name: "new-parent")
    child = author.books.build(title: nil)
    result, writes, error = trace { author.save }
    show_saves("author.save", result, writes, error)
    state("author", author)
    state("child", child)

    case_title "2.7 has_many autosave: false: invalid new child, save parent"
    author = AuthorManyAutosaveOff.new(name: "new-parent")
    child = author.books.build(title: nil)
    result, writes, error = trace { author.save }
    show_saves("author.save", result, writes, error)
    state("author", author)
    note "Validation is separate from autosave. validate still defaults to true."

    case_title "2.8 has_many validate: false: invalid new child, save parent"
    author = AuthorManyValidateOff.new(name: "new-parent")
    child = author.books.build(title: nil)
    result, writes, error = trace { author.save }
    show_saves("author.save", result, writes, error)
    state("author", author)
    state("child", child)
    puts "  child.author_id=#{child.author_id.inspect}"
    note "Parent saves, but the invalid child still cannot be inserted."

    case_title "2.9 has_one: new parent + built child, save parent"
    author = AuthorOne.new(name: "new-parent")
    child = author.build_book(title: "child")
    result, writes, error = trace { author.save }
    show_saves("author.save", result, writes, error)
    puts "  author.persisted=#{author.persisted?} child.persisted=#{child.persisted?} " \
         "child.author_id=#{child.author_id.inspect}"

    case_title "2.10 has_one: existing dirty child, save parent (default)"
    author = AuthorOne.create!(name: "old-parent")
    child = author.create_book!(title: "old-child")
    child.title = "dirty-child"
    author.name = "dirty-parent"
    result, writes, error = trace { author.save }
    show_saves("author.save", result, writes, error)
    puts "  DB parent.name=#{AuthorOne.where(id: author.id).pick(:name).inspect}"
    puts "  DB child.title=#{db_book_title(child.id).inspect}"

    case_title "2.11 has_one autosave: true: existing dirty child, save parent"
    author = AuthorOneAuto.create!(name: "old-parent")
    child = author.create_book!(title: "old-child")
    child.title = "dirty-child"
    author.name = "dirty-parent"
    result, writes, error = trace { author.save }
    show_saves("author.save", result, writes, error)
    puts "  DB parent.name=#{AuthorOneAuto.where(id: author.id).pick(:name).inspect}"
    puts "  DB child.title=#{db_book_title(child.id).inspect}"
  end

  # ------------------------------------------------------------------------
  def run_immediate_writes
    banner "PART 3. Immediate writes: build, create, <<, and assignment"

    case_title "3.1 build vs create on a persisted parent"
    author = AuthorCollection.create!(name: "parent")
    built = author.books.build(title: "built")
    puts "  after build: persisted=#{built.persisted?} id=#{built.id.inspect}"
    result, writes, error = trace { author.books.create!(title: "created") }
    show_saves("author.books.create!", result, writes, error)

    case_title "3.2 collection << on a persisted parent"
    author = AuthorCollection.create!(name: "parent")
    book = BookChild.new(title: "pushed")
    result, writes, error = trace { author.books << book }
    show_saves("author.books << book", result, writes, error)
    puts "  book.persisted=#{book.persisted?} id=#{book.id.inspect} author_id=#{book.author_id.inspect}"
    note "<< saves the child immediately when the parent already has an id."

    case_title "3.3 collection << on a NEW parent"
    author = AuthorCollection.new(name: "new-parent")
    book = BookChild.new(title: "pushed")
    result, writes, error = trace { author.books << book }
    show_saves("author.books << book", result, writes, error)
    puts "  after <<: author.persisted=#{author.persisted?} book.persisted=#{book.persisted?}"
    result, writes, error = trace { author.save }
    show_saves("author.save afterwards", result, writes, error)
    puts "  after save: author.persisted=#{author.persisted?} book.persisted=#{book.persisted?} " \
         "book.author_id=#{book.author_id.inspect}"

    case_title "3.4 has_many assignment on a persisted parent: books = [new_book]"
    author = AuthorCollection.create!(name: "parent")
    old_book = author.books.create!(title: "old")
    new_book = BookChild.new(title: "new")
    result, writes, error = trace { author.books = [ new_book ] }
    show_saves("author.books = [new_book]", result, writes, error)
    puts "  new_book.persisted=#{new_book.persisted?} id=#{new_book.id.inspect}"
    puts "  old_book row: #{BookChild.where(id: old_book.id).pick(:title, :author_id).inspect}"

    case_title "3.5 has_one assignment on a persisted parent: book = new_book"
    author = AuthorOne.create!(name: "parent")
    old_book = author.create_book!(title: "old")
    new_book = BookChild.new(title: "new")
    result, writes, error = trace { author.book = new_book }
    show_saves("author.book = new_book", result, writes, error)
    puts "  new_book.persisted=#{new_book.persisted?} id=#{new_book.id.inspect}"
    puts "  old_book row: #{BookChild.where(id: old_book.id).pick(:title, :author_id).inspect}"

    case_title "3.6 has_many delete vs destroy on a persisted parent"
    author = AuthorCollection.create!(name: "parent")
    kept_null = author.books.create!(title: "deleted-from-collection")
    removed = author.books.create!(title: "destroyed-from-collection")
    result, writes, error = trace { author.books.delete(kept_null) }
    show_saves("author.books.delete(child)", result, writes, error)
    puts "  child row after delete: #{BookChild.where(id: kept_null.id).pick(:title, :author_id).inspect}"
    result, writes, error = trace { author.books.destroy(removed) }
    show_saves("author.books.destroy(child)", result, writes, error)
    puts "  child exists after destroy: #{BookChild.exists?(removed.id)}"
  end

  # ------------------------------------------------------------------------
  def run_inverse_of
    banner "PART 4. inverse_of: same object in memory on both sides"

    case_title "4.1 With inverse_of"
    author = AuthorInverse.new(name: "parent")
    book = author.books.build(title: "child")
    puts "  book.author.equal?(author) => #{book.author.equal?(author)}"
    puts "  book.valid? => #{book.valid?} errors=#{book.errors.full_messages.inspect}"

    case_title "4.2 Without inverse_of"
    author = AuthorNoInverse.new(name: "parent")
    book = author.books.build(title: "child")
    puts "  book.author => #{book.author.inspect}"
    puts "  book.valid? => #{book.valid?} errors=#{book.errors.full_messages.inspect}"
    note "Without inverse_of, the child does not see the parent until it is saved/reloaded."
  end

  # ------------------------------------------------------------------------
  def run_habtm_and_through
    banner "PART 5. HABTM and has_many :through"

    case_title "5.1 HABTM: persisted order + new book, push <<"
    order = Order.create!(name: "order")
    book = BookChild.new(title: "habtm-book")
    result, writes, error = trace { order.books << book }
    show_saves("order.books << book", result, writes, error)
    puts "  book.persisted=#{book.persisted?} id=#{book.id.inspect}"
    join_count = ActiveRecord::Base.connection.select_value(
      "SELECT COUNT(*) FROM books_orders WHERE order_id=#{order.id} AND book_id=#{book.id}"
    )
    puts "  join rows for this pair=#{join_count}"

    case_title "5.2 HABTM: new order + new book, push then save order"
    order = Order.new(name: "new-order")
    book = BookChild.new(title: "new-book")
    result, writes, error = trace { order.books << book }
    show_saves("order.books << book", result, writes, error)
    puts "  after push: order.persisted=#{order.persisted?} book.persisted=#{book.persisted?}"
    result, writes, error = trace { order.save! }
    show_saves("order.save!", result, writes, error)
    puts "  after save: order.persisted=#{order.persisted?} book.persisted=#{book.persisted?}"
    join_count = ActiveRecord::Base.connection.select_value(
      "SELECT COUNT(*) FROM books_orders WHERE order_id=#{order.id} AND book_id=#{book.id}"
    )
    puts "  join rows for this pair=#{join_count}"

    case_title "5.3 has_many :through: supplier.authors << author"
    supplier = Supplier.create!(name: "supplier")
    author = Author.create!(name: "through-author")
    before = BookThrough.where(supplier_id: supplier.id).count
    result, writes, error = trace { supplier.authors << author }
    show_saves("supplier.authors << author", result, writes, error)
    after = BookThrough.where(supplier_id: supplier.id).count
    puts "  through rows before=#{before} after=#{after}"
    puts "  created through row (title, author_id)=#{BookThrough.where(supplier_id: supplier.id).pluck(:title, :author_id).inspect}"
    note "The through model (Book here) is what gets saved. Its own validations matter."
  end

  # ------------------------------------------------------------------------
  def run_dependent
    banner "PART 6. dependent: what happens when the parent is destroyed"

    parents = {
      destroy: ParentDestroy,
      delete_all: ParentDeleteAll,
      nullify: ParentNullify,
      restrict_with_error: ParentRestrictError,
      restrict_with_exception: ParentRestrictException
    }

    parents.each do |label, klass|
      case_title "dependent: #{label}"
      DESTROYED_TITLES.clear

      parent = klass.create!(name: "parent")
      children = 2.times.map { |i| DependentChild.create!(title: "child-#{i}", author_id: parent.id) }
      child_ids = children.map(&:id)

      result, writes, error = trace { parent.destroy }
      show_saves("parent.destroy", result, writes, error)
      puts "  parent persisted=#{parent.persisted?} errors=#{parent.errors.full_messages.inspect}"
      puts "  before_destroy callbacks=#{DESTROYED_TITLES.inspect}"
      rows = DependentChild.where(id: child_ids).pluck(:id, :author_id)
      puts "  children still present=#{rows.map(&:first).inspect}"
      puts "  their author_id values=#{rows.map(&:last).inspect}"
    end
  end

  # ------------------------------------------------------------------------
  def run_nested_attributes
    banner "PART 7. accepts_nested_attributes_for: parent save drives children"

    case_title "7.1 new parent + children_attributes"
    parent = CategoryNested.new(name: "nested-parent")
    parent.children_attributes = [ { name: "nested-child" } ]
    child = parent.children.first
    puts "  before save: child.persisted=#{child.persisted?}"
    result, writes, error = trace { parent.save }
    show_saves("parent.save", result, writes, error)
    puts "  after save: parent.persisted=#{parent.persisted?} child.persisted=#{child.persisted?} " \
         "child.parent_id=#{child.parent_id.inspect}"

    case_title "7.2 update child through nested attributes"
    result, writes, error = trace do
      parent.update!(children_attributes: [ { id: child.id, name: "nested-child-renamed" } ])
    end
    show_saves("parent.update!", result, writes, error)
    puts "  DB child.name=#{CategoryNested.where(id: child.id).pick(:name).inspect}"

    case_title "7.3 delete child with _destroy"
    result, writes, error = trace do
      parent.update!(children_attributes: [ { id: child.id, _destroy: "1" } ])
    end
    show_saves("parent.update!(_destroy: 1)", result, writes, error)
    puts "  child exists=#{CategoryNested.exists?(child.id)}"
  end
end

AssociationSavingLab.run!
