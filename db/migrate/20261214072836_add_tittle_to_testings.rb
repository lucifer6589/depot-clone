class AddTittleToTestings < ActiveRecord::Migration[8.1]
  def change
    add_column :testings, :title, :string
  end
end
