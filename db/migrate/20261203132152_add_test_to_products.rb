class AddTestToProducts < ActiveRecord::Migration[8.1]
  def change
    add_column :products, :test, :integer, default: 0
  end
end
