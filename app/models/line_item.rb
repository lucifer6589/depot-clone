class LineItem < ApplicationRecord
  belongs_to :order, optional: true
  belongs_to :product
  belongs_to :cart, optional: true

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
end
