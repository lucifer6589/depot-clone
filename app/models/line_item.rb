class LineItem < ApplicationRecord
  belongs_to :order, optional: true
  belongs_to :product
  belongs_to :cart, optional: true

  # YOUR CODE: uncomment these two callbacks, then compare LineItem.new
  # with LineItem.find(...) in the console.
  after_initialize :log_after_initialize
  after_find :log_after_find

  # YOUR CODE: uncomment this probe, then use it in the console while you
  # try build_cart / create_cart! / cart= / save! / reload_cart / reset_cart.
  
  def cart_association_state
    {
      cached: association(:cart).loaded?,
      changed: cart_changed?,
      previously_changed: cart_previously_changed?,
      cart_id: cart_id
    }
  end

  def total_price
    product.price * quantity
  end

  private

  # Supporting helpers for the after_find / after_initialize exercise.
  def log_after_initialize
    puts "[LineItem #{id.inspect}] after_initialize"
  end

  def log_after_find
    puts "[LineItem #{id.inspect}] after_find"
  end
end
