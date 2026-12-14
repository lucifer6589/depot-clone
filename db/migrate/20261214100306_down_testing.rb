class DownTesting < ActiveRecord::Migration[8.1]
  def up
    puts "going up"
  end

  def down 
    raise ActiveRecord::IrreversibleMigration, "cannot down this irreversible migration"
  end
end
