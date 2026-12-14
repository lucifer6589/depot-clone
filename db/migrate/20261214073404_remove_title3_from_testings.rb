class RemoveTitle3FromTestings < ActiveRecord::Migration[8.1]
  def change
    remove_column :testings, :title3, :string
  end
end
