class CreateAuthorsAndBooks < ActiveRecord::Migration[8.1]
  def change
    create_table :authors do |t|
      t.string :name

      t.timestamps
    end

    create_table :books do |t|
      t.string :title
      t.bigint :author_id

      t.timestamps
    end
    add_index :books, :author_id
  end
end
