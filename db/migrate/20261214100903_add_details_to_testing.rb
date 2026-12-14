class AddDetailsToTesting < ActiveRecord::Migration[8.1]
  def change
    add_column :testings, :title5, :string
    add_column :testings, :title6, :string
  end
end
