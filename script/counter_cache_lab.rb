# RAILS_ENV=test bin/rails runner script/counter_cache_lab.rb
module CounterCacheLab
  # 1. Order -> orders_count, stored on the customer.
  class Customer < ApplicationRecord
    self.table_name = "customers"
    has_many :orders, class_name: "CounterCacheLab::Order", inverse_of: :customer
  end

  class Order < ApplicationRecord
    self.table_name = "orders"
    belongs_to :customer, class_name: "CounterCacheLab::Customer", counter_cache: true
  end

  # 2. Same tables, different Ruby names. Try replacing :orders_count with true.
  class Buyer < ApplicationRecord
    self.table_name = "customers"
    has_many :receipts, class_name: "CounterCacheLab::Purchase",
      foreign_key: :customer_id, inverse_of: :shopper
  end

  class Purchase < ApplicationRecord
    self.table_name = "orders"
    belongs_to :shopper, class_name: "CounterCacheLab::Buyer",
      foreign_key: :customer_id, counter_cache: :orders_count
  end

  def self.check(action, parents, collection, expected)
    cached = parents.map { |parent| parent.reload.orders_count }
    actual = parents.map { |parent| parent.public_send(collection).count }
    puts "#{action.ljust(18)} cached #{cached.inspect}   SQL count #{actual.inspect}"
    raise "Expected #{expected.inspect}" unless cached == expected && actual == expected
  end

  def self.demo(parent_class, collection, owner)
    parents = [ parent_class.create!, parent_class.create! ]
    a, b = parents
    child = parent_class.reflect_on_association(collection).klass
    column = child.reflect_on_association(owner).counter_cache_column
    puts "\n#{child.name} belongs_to :#{owner} -> #{parent_class.table_name}.#{column}"
    raise "Missing #{column}. Check counter_cache on #{child}." unless a.has_attribute?(column)

    check("Start [A, B]", parents, collection, [ 0, 0 ])
    item = child.create!(owner => a)
    check("Create for A", parents, collection, [ 1, 0 ])
    item.update!(owner => b)
    check("Move A -> B", parents, collection, [ 0, 1 ])
    item.destroy!
    check("Destroy", parents, collection, [ 0, 0 ])
  end

  ApplicationRecord.transaction(requires_new: true) do
    demo(Customer, :orders, :customer)
    demo(Buyer, :receipts, :shopper)
    raise ActiveRecord::Rollback
  end
end
