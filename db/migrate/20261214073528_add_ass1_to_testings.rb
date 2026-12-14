class AddAss1ToTestings < ActiveRecord::Migration[8.1]
  def change
    add_column :testings, :ass1, :string
    add_reference :testings, :products, null: false, foreign_key: true
  end
end
