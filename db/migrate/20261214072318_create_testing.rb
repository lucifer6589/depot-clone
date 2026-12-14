class CreateTesting < ActiveRecord::Migration[8.1]
  def change
    create_table :testings do |t|
      t.string :name
      t.timestamps
    end
  end
end
