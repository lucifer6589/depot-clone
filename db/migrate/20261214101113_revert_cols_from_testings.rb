class RevertColsFromTestings < ActiveRecord::Migration[8.1]
  def change
    revert do 
      add_column :testings, :title7, :string
      add_column :testings, :title8, :string
    end

    say "custom message doing migration", true
  end
end
