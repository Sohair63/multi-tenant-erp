# frozen_string_literal: true

class Order < TenantRecord
  ORDER_STATUSES = %w[pending confirmed shipped delivered cancelled]

  belongs_to :shop
  belongs_to :user

  has_many :order_items, dependent: :destroy

  validates :status, presence: true, inclusion: { in: ORDER_STATUSES }

  def total_amount
    order_items.sum { |item| item.quantity * item.unit_price }
  end
end
