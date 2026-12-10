# Destroy callback lab
#
# Run it with:
#   bin/rails runner script/destroy_callback_lab.rb
#
# Or from rails console:
#   load Rails.root.join("script/destroy_callback_lab.rb")
#
# The lab reuses the existing `notes` table so it does not need a migration.
# Every record it creates is deleted again at the end of its scenario.
#
# The important question is always:
#   "Did the DELETE statement run, and did the transaction COMMIT?"
#
# before_destroy  -> runs before DELETE
# after_destroy   -> runs after DELETE, but still inside the transaction
# after_commit    -> runs after COMMIT, so the DELETE is already permanent
# after_rollback  -> runs when the transaction rolls back

require "securerandom"

module DestroyCallbackLab
  # A sandbox model that writes to the existing notes table. We use separate
  # subclasses so each scenario can have its own callbacks without affecting
  # the real Note model.
  class Base < ApplicationRecord
    self.table_name = "notes"
    self.inheritance_column = :_type_disabled
  end

  # 1. A controlled stop: throw :abort in before_destroy.
  #
  # This is what Product#ensure_not_referenced_by_any_line_item does.
  class AbortInBeforeDestroy < Base
    before_destroy do
      errors.add(:base, "cannot destroy this record")
      puts "  before_destroy: add error + throw :abort"
      throw :abort
    end

    after_destroy { puts "  after_destroy ran" }
    after_commit(on: :destroy) { puts "  after_commit ran" }
    after_rollback { puts "  after_rollback ran" }
  end

  # 2. An exception that is not rescued inside the callback.
  class RaiseInBeforeDestroy < Base
    before_destroy do
      puts "  before_destroy: raise"
      raise "boom in before_destroy"
    end

    after_destroy { puts "  after_destroy ran" }
    after_commit(on: :destroy) { puts "  after_commit ran" }
    after_rollback { puts "  after_rollback ran" }
  end

  # 3. Same raise, but rescued INSIDE the callback. The callback finishes
  #    normally, so Rails continues with the destroy.
  class RescueInsideBeforeDestroy < Base
    before_destroy do
      puts "  before_destroy: raise, then rescue inside callback"
      begin
        raise "boom rescued inside before_destroy"
      rescue => e
        puts "  rescued: #{e.message}"
      end
    end

    after_destroy { puts "  after_destroy ran" }
    after_commit(on: :destroy) { puts "  after_commit ran" }
  end

  # 4. Raise after DELETE, but before COMMIT.
  class RaiseInAfterDestroy < Base
    after_destroy do
      puts "  after_destroy: raise"
      raise "boom in after_destroy"
    end

    after_commit(on: :destroy) { puts "  after_commit ran" }
    after_rollback { puts "  after_rollback ran" }
  end

  # 5. Same raise in after_destroy, rescued inside the callback.
  class RescueInsideAfterDestroy < Base
    after_destroy do
      puts "  after_destroy: raise, then rescue inside callback"
      begin
        raise "boom rescued inside after_destroy"
      rescue => e
        puts "  rescued: #{e.message}"
      end
    end

    after_commit(on: :destroy) { puts "  after_commit ran" }
  end

  # 6. Raise after COMMIT. There is no transaction left to roll back.
  class RaiseInAfterCommit < Base
    after_commit(on: :destroy) do
      puts "  after_commit: raise"
      raise "boom in after_commit"
    end

    after_rollback { puts "  after_rollback ran" }
  end

  # 7. throw :abort in after_destroy is not the normal use. It raises
  #    UncaughtThrowError and the transaction rolls back.
  class AbortInAfterDestroy < Base
    after_destroy do
      puts "  after_destroy: throw :abort"
      throw :abort
    end

    after_commit(on: :destroy) { puts "  after_commit ran" }
    after_rollback { puts "  after_rollback ran" }
  end

  module_function

  def create_record(klass, label)
    klass.create!(content: "destroy-callback-lab-#{label}-#{SecureRandom.hex(4)}")
  end

  def row_exists?(record)
    Base.where(id: record.id).exists?
  end

  def report(record)
    puts "  destroy result state:"
    puts "    persisted?       = #{record.persisted?}"
    puts "    destroyed?       = #{record.destroyed?}"
    puts "    row still in DB? = #{row_exists?(record)}"
    puts "    errors           = #{record.errors.full_messages.inspect}" if record.errors.any?
  end

  def cleanup(record)
    # delete_all is intentional: it skips callbacks and only removes this
    # lab record after we have printed the result.
    Base.where(id: record.id).delete_all
  end

  def scenario(title, klass)
    puts "\n=== #{title} ==="
    record = create_record(klass, title.downcase.gsub(/\W+/, "-"))

    begin
      result = record.destroy
      puts "  destroy returned: #{result.inspect}"
    rescue => e
      puts "  destroy raised: #{e.class}: #{e.message}"
    end

    report(record)
    cleanup(record)
  end

  def run!
    puts "Destroy callback lab"
    puts "Each scenario creates one temporary row in the notes table."

    scenario("throw :abort in before_destroy", AbortInBeforeDestroy)
    scenario("raise in before_destroy", RaiseInBeforeDestroy)
    scenario("raise rescued inside before_destroy", RescueInsideBeforeDestroy)
    scenario("raise in after_destroy", RaiseInAfterDestroy)
    scenario("raise rescued inside after_destroy", RescueInsideAfterDestroy)
    scenario("raise in after_commit", RaiseInAfterCommit)
    scenario("throw :abort in after_destroy", AbortInAfterDestroy)

    puts "\n=== destroy! after throw :abort ==="
    record = create_record(AbortInBeforeDestroy, "destroy-bang")
    begin
      record.destroy!
    rescue => e
      puts "  destroy! raised: #{e.class}: #{e.message}"
    end
    report(record)
    cleanup(record)

    puts "\nDone."
  end
end

DestroyCallbackLab.run!
