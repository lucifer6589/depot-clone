ENV["RAILS_ENV"] ||= "test"
require_relative "../config/environment"
require "rails/test_help"
require_relative "test_helpers/session_test_helper"

# This Postgres user is not allowed to validate constraints (permission denied
# on pg_constraint), so skip Rails' post-fixture FK check.
ActiveRecord.verify_foreign_keys_for_fixtures = false

# This Postgres user cannot disable FK triggers. Rails deletes fixture rows in
# the same order it inserts them, so delete in reverse (dependents first).
module ReverseFixtureDeletes
  def insert_fixtures_set(fixture_set, tables_to_delete = [])
    super(fixture_set, tables_to_delete.reverse)
  end
end
ActiveRecord::ConnectionAdapters::PostgreSQLAdapter.prepend(ReverseFixtureDeletes)

module ActiveSupport
  class TestCase
    # Run tests in parallel with specified workers
    parallelize(workers: :number_of_processors)

    # Setup all fixtures in test/fixtures/*.yml for all tests.
    fixtures :all

    # This Postgres user cannot disable FK triggers, so insert fixtures in
    # dependency order (referenced tables first) instead of alphabetical order.
    self.fixture_table_names = begin
      tables = fixture_table_names.to_h do |name|
        [ name, name.singularize.camelize.constantize.table_name ]
      rescue NameError
        [ name, name ]
      end

      dependencies = tables.to_h do |name, table|
        referenced = ActiveRecord::Base.connection.foreign_keys(table).map(&:to_table)
        [ name, (referenced & tables.values) - [ table ] ]
      end

      remaining = fixture_table_names.dup
      ordered = []

      until remaining.empty?
        ready = remaining.select do |name|
          dependencies[name].all? { |table| ordered.any? { |done| tables[done] == table } }
        end

        if ready.empty?
          ordered.concat(remaining) # circular dependency: fall back
          break
        end

        ordered.concat(ready)
        remaining -= ready
      end

      ordered
    end

    # Add more helper methods to be used by all tests here...
    def login_as(user)
      get users_path

      post session_path, params: {
        email_address: user.email_address,
        password: "password"
      }
    end
  end
end
