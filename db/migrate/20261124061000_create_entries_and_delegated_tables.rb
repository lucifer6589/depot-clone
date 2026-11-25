class CreateEntriesAndDelegatedTables < ActiveRecord::Migration[8.1]
  def change
    create_table :entries do |t|
      t.string :entryable_type, null: false
      t.bigint :entryable_id, null: false

      t.timestamps
    end
    add_index :entries, [:entryable_type, :entryable_id]

    create_table :messages do |t|
      t.string :subject
      t.text :body

      t.timestamps
    end

    create_table :notes do |t|
      t.text :content

      t.timestamps
    end
  end
end
