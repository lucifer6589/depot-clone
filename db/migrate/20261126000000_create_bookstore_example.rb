class CreateBookstoreExample < ActiveRecord::Migration[8.1]
  def change
    # Author fields used by the Query Interface guide examples.
    add_column :authors, :first_name, :string
    add_column :authors, :last_name, :string

    create_table :suppliers do |t|
      t.string :name

      t.timestamps
    end

    create_table :customers do |t|
      t.string :first_name
      t.string :last_name
      t.string :email
      t.integer :visits, default: 0, null: false
      t.integer :orders_count, default: 0, null: false
      t.boolean :locked, default: false, null: false

      t.timestamps
    end

    # Book fields used throughout the guide.
    add_column :books, :out_of_print, :boolean, default: false, null: false
    add_column :books, :year_published, :integer
    add_column :books, :price, :decimal, precision: 8, scale: 2
    add_reference :books, :supplier, foreign_key: true

    # Order fields used by the guide. customer is optional so the Depot
    # checkout flow (which does not know about customers) keeps working.
    add_column :orders, :status, :integer
    add_reference :orders, :customer, foreign_key: true

    create_table :reviews do |t|
      t.references :book, null: false, foreign_key: true
      t.references :customer, null: false, foreign_key: true
      t.text :body
      t.integer :state, default: 0, null: false

      t.timestamps
    end

    # Join table for Book has_and_belongs_to_many :orders.
    create_table :books_orders, id: false do |t|
      t.references :book, null: false, foreign_key: true
      t.references :order, null: false, foreign_key: true
    end
    add_index :books_orders, [ :book_id, :order_id ], unique: true
  end
end
