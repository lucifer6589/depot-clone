class Book < ApplicationRecord
  # The association is named `writer` and uses a custom foreign key, so Rails
  # cannot guess the inverse automatically. This is from the earlier
  # associations exercise; the Query Interface guide uses `author`.
  belongs_to :writer, class_name: "Author", foreign_key: "author_id"
  # belongs_to :author, optional: true

  enum :status, [:pending, :shipped]

  belongs_to :supplier, optional: true
  belongs_to :author, optional: true
  has_many :reviews
  has_and_belongs_to_many :orders, join_table: "books_orders"

  # default_scope { where(out_of_print: true) }
  scope :in_print, -> { where(out_of_print: false) }
  scope :out_of_print, -> { where(out_of_print: true) }
  scope :old, -> { where(year_published: ...50.years.ago.year) }
  scope :out_of_print_and_expensive, -> { out_of_print.where("price > 500") }
  scope :costs_more_than, ->(amount) { where("price > ?", amount) }

  def lazy_method
    p = Book.where("id < 100")
    p p.class
  end
end
