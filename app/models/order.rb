require "pago"

class Order < ApplicationRecord
  ORDER_CALLBACK = OrderCallback.new

  has_many :line_items, dependent: :destroy
  # YOUR CODE: comment the line above, uncomment this one, and repeat the
  # new-order + build experiment to see autosave: false on has_many.
  # has_many :line_items, dependent: :destroy, autosave: false

  has_many :support_requests, dependent: :nullify
  has_many :comments, as: :commentable, dependent: :destroy

  # Query Interface guide (bookstore example). `customer` is optional so the
  # existing Depot checkout flow, which has no customer, still works.
  belongs_to :customer, optional: true
  has_and_belongs_to_many :books, join_table: "books_orders"

  # Two-way assignment practice. SupportRequest already has belongs_to :order.
  has_one :support_request

  # YOUR CODE: comment the line above, uncomment this one, and repeat the
  # save experiment to see what autosave: false changes.
  # has_one :support_request, autosave: false

  enum :pay_type, {
    "Check" => 0,
    "Credit card" => 1,
    "Purchase order" => 2
  }

  enum :status, [ :shipped, :being_packed, :complete, :cancelled ]
  scope :created_before, ->(time) { where(created_at: ...time) }

  validates :name, :address, :email, presence: true
  validates :pay_type, inclusion: pay_types.keys

  # Symbol callbacks from the previous experiment. Uncomment to compare.
  after_save :log_order_saved
  after_commit :log_order_committed, on: %i[create update]

  # YOUR CODE: uncomment the four callback-object registrations below
  after_save ORDER_CALLBACK
  before_commit ORDER_CALLBACK
  after_commit ORDER_CALLBACK, on: %i[create update]
  after_rollback ORDER_CALLBACK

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

  # Supporting helpers for the multiple-instances experiment. They include the
  # Ruby object_id so you can tell which instance ran the callback.
  def log_order_saved
    Rails.logger.info "[Order ##{id}] after_save   object_id=#{object_id} name=#{name.inspect}"
  end

  def log_order_committed
    Rails.logger.info "[Order ##{id}] after_commit object_id=#{object_id} name=#{name.inspect}"
  end
end
