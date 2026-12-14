class AddTitle4ToTestings < ActiveRecord::Migration[8.1]
  def change
    add_column :testings, :title4, :string, null: false
  end
end
