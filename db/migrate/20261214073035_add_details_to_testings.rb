class AddDetailsToTestings < ActiveRecord::Migration[8.1]
  def change
    add_column :testings, :title2, :string
    add_column :testings, :title3, :string
  end
end
