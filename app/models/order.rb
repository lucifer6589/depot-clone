require "pago"

class Order < ApplicationRecord
  has_many :line_items, dependent: :destroy
  has_many :support_requests, dependent: :nullify

  enum :pay_type, {
    "Check" => 0,
    "Credit card" => 1,
    "Purchase order" => 2
  }
  validates :name, :address, :email, presence: true
  validates :pay_type, inclusion: pay_types.keys

  # YOUR CODE: uncomment the line below
  after_commit :log_order_committed, on: :create
  after_save :log_order_committed

  def charge!(pay_type_params)
    payment_details = {}
    payment_method = nil

    case pay_type
    when "Check"
      payment_method = :check
      payment_details[:routing] = pay_type_params[:routing_number]
      payment_details[:account] = pay_type_params[:account_number]

    when "Credit card"
      payment_method = :credit_card
      month, year = pay_type_params[:expiration_date].split("/")
      payment_details[:cc_num] = pay_type_params[:credit_card_number]
      payment_details[:expiration_month] = month
      payment_details[:expiration_year] = year

    when "Purchase order"
      payment_method = :po
      payment_details[:po_num] = pay_type_params[:po_number]
    end

    payment_result = Pago.make_payment(
      order_id: id,
      payment_method: payment_method,
      payment_details: payment_details
    )

    if payment_result.succeeded?
      OrderMailer.received(self).deliver_later
    else
      raise payment_result.error
    end
  end

  def add_line_items_from_cart(cart)
    cart.line_items.each do |item|
      item.cart_id = nil
      line_items << item
    end
  end

  private

  # Supporting helper for the after_commit exercise. A real app would enqueue
  # a job or send an email here, only after the order is safely committed.
  def log_order_committed
    Rails.logger.info "[Order ##{id}] committed - confirmation email would go to #{email}"
  end
end
