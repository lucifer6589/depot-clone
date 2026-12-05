class AddTest3ToProducts < ActiveRecord::Migration[8.1]
  def change
    change_column_default :products, :test, from: 0, to: 1
  end
end
