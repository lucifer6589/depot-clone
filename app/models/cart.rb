class Cart < ApplicationRecord
  before_destroy :ensure
  has_many :line_items,
    # YOUR CODE: uncomment the four callback lines below
    before_add: :log_before_add,
    after_add: :log_after_add,
    before_remove: :log_before_remove,
    after_remove: :log_after_remove,
    dependent: :destroy
  private def ensure
    puts "hiiii"
  end
  def add_product(product)
    current_item = line_items.find_by(product_id: product.id)

    if current_item
      current_item.quantity += 1
    else
      current_item = line_items.build(product_id: product.id)
    end

    current_item
  end

  def total_price
    line_items.sum { |item| item.total_price }
  end

  # YOUR CODE: uncomment this probe, then call cart.line_items_cached? in
  # the console before and after you first read cart.line_items.
  #
  def line_items_cached?
    line_items.loaded?
  end

  private

  # Supporting helpers for the callback exercise: they write to the Rails log.
  def log_before_add(line_item)
    Rails.logger.info "[cart #{id}] before_add: #{line_item.product.title}"
  end

  def log_after_add(line_item)
    Rails.logger.info "[cart #{id}] after_add: #{line_item.product.title}"
  end

  def log_before_remove(line_item)
    Rails.logger.info "[cart #{id}] before_remove: #{line_item.product.title}"
  end

  def log_after_remove(line_item)
    Rails.logger.info "[cart #{id}] after_remove: #{line_item.product.title}"
  end
end
