# Scope + callback SQL lab
#
# Run it with:
#   bin/rails runner script/scope_callback_lab.rb
#
# Or inside rails console:
#   load Rails.root.join("script/scope_callback_lab.rb")
#
# What this lab shows:
#   1. Calling a scope as a normal filter.
#   2. Calling the same scope inside a before_destroy callback.
#   3. How the final method (to_a, count, exists?) changes the SELECT query.
#
# It uses the existing `notes` table, creates temporary records, and deletes
# them again. No migration is needed.

require "securerandom"

module ScopeCallbackLab
  LAB_PREFIX = "scope-callback-lab-#{SecureRandom.hex(4)}"

  class Base < ApplicationRecord
    self.table_name = "notes"
    self.inheritance_column = :_type_disabled

    # A normal scope. It only adds a WHERE clause; it does not run SQL yet.
    scope :matching, ->(text) { where("content LIKE ?", "%#{text}%") }
  end

  # This callback calls the scope while `destroy` is running.
  class DestroyWithScopeCallback < Base
    before_destroy do
      puts "  before_destroy is calling: self.class.matching(prefix).to_a"
      records = self.class.matching(ScopeCallbackLab::LAB_PREFIX).to_a
      puts "  callback found #{records.size} matching row(s)"
    end
  end

  # Same idea, but the callback ends with .count instead of .to_a.
  class DestroyWithScopeCount < Base
    before_destroy do
      puts "  before_destroy is calling: self.class.matching(prefix).count"
      count = self.class.matching(ScopeCallbackLab::LAB_PREFIX).count
      puts "  callback count: #{count}"
    end
  end

  # A callback can use a scope to decide whether destruction is allowed.
  class DestroyWithScopeAbort < Base
    before_destroy do
      puts "  before_destroy is calling: matching(prefix).where.not(id: id).exists?"
      if self.class.matching(ScopeCallbackLab::LAB_PREFIX).where.not(id: id).exists?
        errors.add(:base, "another lab row still exists")
        puts "  another row matched, so throw :abort"
        throw :abort
      end
    end
  end

  module_function

  def create_record(klass, label)
    klass.create!(content: "#{LAB_PREFIX}-#{label}")
  end

  # Capture SQL without changing the application logger for the whole process.
  def capture_sql
    queries = []

    subscription = ActiveSupport::Notifications.subscribe("sql.active_record") do |*args|
      event = ActiveSupport::Notifications::Event.new(*args)
      sql = event.payload[:sql]
      name = event.payload[:name]

      next if name == "SCHEMA"

      # Keep the lab focused on our table and the transaction boundaries.
      if sql.include?('"notes"') || sql.start_with?("BEGIN", "COMMIT", "ROLLBACK", "SAVEPOINT")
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

  def cleanup(ids)
    Base.where(id: ids).delete_all
  end

  def run!
    puts "Scope + callback SQL lab"
    puts "Temporary content prefix: #{LAB_PREFIX}"

    ids = []
    ids << create_record(Base, "one").id
    ids << create_record(Base, "two").id
    ids << create_record(Base, "three").id

    puts "\n=== 1. Scope used separately as a filter ==="
    puts "Code: Base.matching(LAB_PREFIX).to_a"
    records = nil
    queries = capture_sql do
      records = Base.matching(LAB_PREFIX).to_a
    end
    puts "  returned #{records.size} record(s)"
    print_queries("SQL fired", queries)

    puts "\n=== 2. Same scope inside before_destroy, ending with .to_a ==="
    puts "Code: record.destroy, and the callback calls matching(prefix).to_a"
    record = create_record(DestroyWithScopeCallback, "destroy-with-to_a")
    ids << record.id
    queries = capture_sql { record.destroy }
    puts "  destroy returned: #{record.destroyed? ? "destroyed" : "not destroyed"}"
    print_queries("SQL fired", queries)

    puts "\n=== 3. Same scope inside before_destroy, ending with .count ==="
    puts "Code: record.destroy, and the callback calls matching(prefix).count"
    record = create_record(DestroyWithScopeCount, "destroy-with-count")
    ids << record.id
    queries = capture_sql { record.destroy }
    puts "  destroy returned: #{record.destroyed? ? "destroyed" : "not destroyed"}"
    print_queries("SQL fired", queries)

    puts "\n=== 4. Scope ending with .exists? ==="
    puts "Code: Base.matching(LAB_PREFIX).exists?"
    answer = nil
    queries = capture_sql do
      answer = Base.matching(LAB_PREFIX).exists?
    end
    puts "  exists? returned: #{answer.inspect}"
    print_queries("SQL fired", queries)

    puts "\n=== 5. Scope in a callback that aborts the destroy ==="
    puts "Code: matching(prefix).where.not(id: id).exists? then throw :abort"
    record = create_record(DestroyWithScopeAbort, "destroy-with-abort")
    ids << record.id
    result = nil
    queries = capture_sql { result = record.destroy }
    puts "  destroy returned: #{result.inspect}"
    puts "  persisted?=#{record.persisted?} destroyed?=#{record.destroyed?}"
    puts "  errors=#{record.errors.full_messages.inspect}"
    print_queries("SQL fired", queries)

    cleanup(ids)
    puts "\nDone. Temporary lab rows removed."
  end
end

ScopeCallbackLab.run!
