class Order < TenantRecord
  belongs_to :shop
  belongs_to :user

  has_many :order_items, dependent: :destroy

  validates :status, presence: true, inclusion: { in: %w[pending confirmed shipped delivered cancelled] }

  before_save :calculate_total

  private

  def calculate_total
    self.total_amount = order_items.sum { |item| item.quantity * item.unit_price }
  end
end
