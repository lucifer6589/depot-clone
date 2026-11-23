class LineItem < ApplicationRecord
  belongs_to :order, optional: true
  belongs_to :product
  belongs_to :cart, optional: true

  # YOUR CODE: uncomment these two callbacks, then compare LineItem.new
  # with LineItem.find(...) in the console.
  after_initialize :log_after_initialize
  after_find :log_after_find

  # YOUR CODE: uncomment ONE line at a time, then create a LineItem.
  # All three forms work, and in all of them `self` is the LineItem.
  # after_create -> { puts "lambda0: self=#{self.class} id=#{id.inspect}" }
  # after_create ->(record) { puts "lambda1: arg=#{record.class} same=#{record.equal?(self)}" }
  # after_create do
  #   puts "block0: self=#{self.class} id=#{id.inspect}"
  # end
  #
  # This form does NOT work for normal callbacks (2 args = around_* only):
  # after_create ->(record, block) { puts "lambda2" }

  # YOUR CODE: uncomment this callback, then try saving a LineItem with
  # quantity: 0. `throw :abort` stops the save.
  before_save :stop_if_quantity_is_zero
  after_save {puts "after save still running after throw abort"}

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

  # Supporting helper for the throw :abort exercise.
  def stop_if_quantity_is_zero
    if quantity.to_i <= 0
      errors.add(:quantity, "must be greater than 0")
      throw :abort
    end
  end
end
