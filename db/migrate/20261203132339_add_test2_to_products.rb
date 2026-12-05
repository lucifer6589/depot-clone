class AddTest2ToProducts < ActiveRecord::Migration[8.1]
  def change
    change_column :products, :test, :integer, default: {from: 0, to: 1}
  end
end
