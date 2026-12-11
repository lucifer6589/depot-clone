# Scoped uniqueness validation SQL lab
#
# Run it with:
#   bin/rails runner script/scoped_uniqueness_lab.rb
#
# Or in rails console:
#   load Rails.root.join("script/scoped_uniqueness_lab.rb")
#
# This lab is about THIS line:
#
#   validates :name, uniqueness: { scope: :parent_id }
#
# It is NOT the same as the `scope :something, -> { ... }` query macro.
#
# The lab reuses the existing `categories` table, creates temporary rows, and
# removes them again. No migration is needed.

require "securerandom"

module ScopedUniquenessLab
  class Base < ApplicationRecord
    self.table_name = "categories"
    self.inheritance_column = :_type_disabled
  end

  # The important validation is here.
  class ScopedCategory < Base
    validates :name, presence: true
    validates :name, uniqueness: { scope: :parent_id }
  end

  module_function

  def unique_name(label)
    "scope-uniqueness-lab-#{label}-#{SecureRandom.hex(3)}"
  end

  def capture_sql
    queries = []

    subscription = ActiveSupport::Notifications.subscribe("sql.active_record") do |*args|
      event = ActiveSupport::Notifications::Event.new(*args)
      sql = event.payload[:sql]
      name = event.payload[:name]

      next if name == "SCHEMA"

      if sql.include?('"categories"') || sql.start_with?("BEGIN", "COMMIT", "ROLLBACK", "SAVEPOINT")
        queries << sql
      end
    end

    yield
    queries
  ensure
    ActiveSupport::Notifications.unsubscribe(subscription) if subscription
  end

  def print_queries(title, queries)
    puts "\n  #{title}:"
    if queries.empty?
      puts "    (no SQL)"
    else
      queries.each { |sql| puts "    #{sql}" }
    end
  end

  def print_result(label, record)
    puts "\n  #{label}"
    puts "    valid?    = #{record.valid?}"
    puts "    errors    = #{record.errors.full_messages.inspect}"
  end

  def cleanup(ids)
    Base.where(id: ids).delete_all
  end

  def run!
    puts "Scoped uniqueness validation lab"

    parent_one = ScopedCategory.create!(name: unique_name("parent-one"))
    parent_two = ScopedCategory.create!(name: unique_name("parent-two"))
    ids = [ parent_one.id, parent_two.id ]

    child_name = unique_name("child")
    sister_name = unique_name("sister")

    child_one = ScopedCategory.create!(
      name: child_name,
      parent_id: parent_one.id
    )
    child_two = ScopedCategory.create!(
      name: sister_name,
      parent_id: parent_one.id
    )
    ids << child_one.id
    ids << child_two.id

    puts "\n=== 1. Scope used separately as a normal filter ==="
    puts "Code: ScopedCategory.where(parent_id: parent_one.id, name: child_name).to_a"
    rows = nil
    queries = capture_sql do
      rows = ScopedCategory.where(parent_id: parent_one.id, name: child_name).to_a
    end
    puts "  returned #{rows.size} row(s)"
    print_queries("SQL fired", queries)

    puts "\n=== 2. Uniqueness validation for a duplicate name in the same parent ==="
    puts "Code: candidate = ScopedCategory.new(name: #{child_name.inspect}, parent_id: #{parent_one.id})"
    puts "      candidate.valid?"
    candidate = ScopedCategory.new(name: child_name, parent_id: parent_one.id)
    queries = capture_sql { candidate.valid? }
    puts "  valid?    = #{candidate.valid?}"
    puts "  errors    = #{candidate.errors.full_messages.inspect}"
    print_queries("SQL fired", queries)

    puts "\n=== 3. Same name, but a different parent ==="
    puts "Code: candidate = ScopedCategory.new(name: #{child_name.inspect}, parent_id: #{parent_two.id})"
    puts "      candidate.valid?"
    candidate = ScopedCategory.new(name: child_name, parent_id: parent_two.id)
    queries = capture_sql { candidate.valid? }
    puts "  valid?    = #{candidate.valid?}"
    puts "  errors    = #{candidate.errors.full_messages.inspect}"
    print_queries("SQL fired", queries)

    puts "\n=== 4. Updating an existing record ==="
    puts "Code: child_two.update(name: #{child_name.inspect})"
    puts "      (child_two is already saved, so Rails must exclude its own id)"
    queries = capture_sql { child_two.update(name: child_name) }
    puts "  update returned: #{child_two.errors.empty? ? "saved" : "not saved"}"
    puts "  errors: #{child_two.errors.full_messages.inspect}"
    print_queries("SQL fired", queries)

    puts "\n=== 5. The same check ending with .exists? ==="
    puts "Code: ScopedCategory.where(parent_id: parent_one.id, name: child_name).exists?"
    answer = nil
    queries = capture_sql do
      answer = ScopedCategory.where(parent_id: parent_one.id, name: child_name).exists?
    end
    puts "  exists? returned: #{answer.inspect}"
    print_queries("SQL fired", queries)

    cleanup(ids)
    puts "\nDone. Temporary lab rows removed."
  end
end

ScopedUniquenessLab.run!
