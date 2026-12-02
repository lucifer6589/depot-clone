class AddStatusToBooks < ActiveRecord::Migration[8.1]
  def change
    # Backs the `enum :status, [ :pending, :shipped ]` in app/models/book.rb.
    add_column :books, :status, :integer, default: 0, null: false
  end
end
