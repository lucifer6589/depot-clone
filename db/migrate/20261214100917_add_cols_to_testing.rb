class AddColsToTesting < ActiveRecord::Migration[8.1]
  def change
    add_column :testings, :title7, :string
    add_column :testings, :title8, :string
  end
end
