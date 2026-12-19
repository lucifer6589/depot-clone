# frozen_string_literal: true

# RAILS_ENV=test bin/rails runner script/association_through_lab.rb
module ThroughLab
  class Reader < ApplicationRecord
    self.table_name = "customers"
    has_many :ratings, class_name: "ThroughLab::Feedback", foreign_key: :customer_id
    has_many :picks, through: :ratings, source: :work
    has_many :unique_picks, -> { distinct }, through: :ratings, source: :work
  end

  class Feedback < ApplicationRecord
    self.table_name = ENV["LAB_CUSTOM_TABLE"] == "1" ? "reading_log" : "reviews"
    belongs_to :work, class_name: "ThroughLab::Volume", foreign_key: :book_id
  end

  class Volume < ApplicationRecord
    self.table_name = "books"
  end

  # Deliberately broken associations stay off the working models.
  class Puzzle < Reader
    has_many :mistake_one, through: :reviews, source: :work
    has_many :mistake_two, through: :ratings, source: :book
    has_many :mistake_three, through: :ratings
  end

  def self.show(owner, name, expected_ids)
    path = owner.class.reflect_on_association(name)
    first = path.through_reflection
    second = path.source_reflection
    relation = owner.public_send(name)
    puts "\n#{owner.class}.find(#{owner.id}).#{name}"
    puts "#{first.name} (#{first.klass}) -> #{second.name} (#{second.klass})"
    puts relation.to_sql
    rows = relation.to_a
    puts rows.map { |row| [ row.class.name, row.id, row.title ] }.inspect
    raise "Unexpected rows for #{name}" unless rows.map(&:id).sort == expected_ids.sort
  end

  def self.run
    ApplicationRecord.transaction(requires_new: true) do
      customer = Customer.create!(first_name: "Mina")
      author = Author.create!(name: "Sam")
      book = author.books.create!(title: "Tides")
      other = author.books.create!(title: "Clouds")
      [ book, book, other ].each { |item| customer.reviews.create!(book: item) }
      puts "reviews [customer_id, book_id]: #{customer.reviews.pluck(:customer_id, :book_id).inspect}"

      ids = [ book.id, book.id, other.id ]
      show(customer, :books, ids)
      show(customer, :reviewed_books, ids)
      if Feedback.table_name == "reading_log"
        # Copy just our three rows under a different physical table name.
        connection = ApplicationRecord.connection
        connection.execute(<<~SQL)
          CREATE TEMP TABLE reading_log ON COMMIT DROP AS
          SELECT * FROM reviews WHERE customer_id = #{connection.quote(customer.id)}
        SQL
      end

      reader = Reader.find(customer.id)
      show(reader, :picks, ids)
      show(reader, :unique_picks, ids.uniq)

      puzzle = Puzzle.find(customer.id)
      %i[mistake_one mistake_two mistake_three].each do |name|
        puts "\nTrying #{name}..."
        puzzle.public_send(name).to_sql
        raise "Expected #{name} to fail"
      rescue ActiveRecord::HasManyThroughAssociationNotFoundError,
             ActiveRecord::HasManyThroughSourceAssociationNotFoundError => error
        puts "#{error.class}: #{error.message}"
      end
      raise ActiveRecord::Rollback
    end
    puts "\nRolled back the sample rows."
  end
end

ThroughLab.run
