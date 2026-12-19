# Counter cache in one minute

**Put the option on the child. Store the number on the parent.**

```ruby
# Order
belongs_to :customer, optional: true, counter_cache: true
# Customer
has_many :orders
```

When an order is created, Rails uses orders.customer_id to find the customer
and increments customers.orders_count. Destroying the order subtracts one.
Moving the order subtracts one from the old customer and adds one to the new one.

## Which name changed?

Each row starts from the example above. Keep the other names unchanged.

| Change | What to do |
|---|---|
| Child class Order becomes Purchase | Set `self.table_name = "orders"` on Purchase, point Customer's association at Purchase with `class_name`, and use `counter_cache: :orders_count`. With true, Purchase expects purchases_count. |
| Child table orders becomes sales | Set `self.table_name = "sales"` on Order. Keep `counter_cache: true`. |
| Customer has_many :receipts | Add `class_name: "Order"` to has_many. Order still writes orders_count. |
| Order belongs_to :shopper | Add `class_name: "Customer", foreign_key: :customer_id` to belongs_to. Keep true. |
| orders.customer_id becomes buyer_id | Set `foreign_key: :buyer_id` on both associations. Keep true. |
| customers.orders_count becomes total_orders | Use `counter_cache: :total_orders` on belongs_to. The column must exist. |

## Try one edit

```bash
RAILS_ENV=test bin/rails runner script/counter_cache_lab.rb
```

Change `counter_cache: :orders_count` to `counter_cache: true` on Purchase.
Run again. The lab checks for the expected column before writing an order.
Why does it ask for purchases_count even though the table is orders and the
collection is receipts? Rails uses the **child class** to guess the column.
Restore the explicit column to make both runs pass.

## Reading the number

* `customer.reload.orders_count` reads the stored value after refreshing the customer.
* `customer.orders.count` asks the database to count matching orders.
* `customer.orders.size` uses loaded records when available. An unloaded association can use a recognized active counter cache.

The lab uses separate models and rolls back. The app's Order currently leaves
the counter off. The bookstore seeds supply example counts manually. Before
enabling it for existing data, reconcile those values with actual orders.
With the conventional counter configured, `Customer.reset_counters(id, :orders)`
recomputes one customer's value. Direct writes such as `Order.where(...).delete_all`
can bypass maintenance and leave the number stale.
