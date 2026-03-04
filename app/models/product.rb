class Product < TenantRecord
  belongs_to :shop, optional: true

  has_many :order_items, dependent: :restrict_with_error

  validates :name, presence: true
  validates :sku, presence: true, uniqueness: true
  validates :price, presence: true, numericality: { greater_than_or_equal_to: 0 }

  scope :master_catalog, -> { where(shop_id: nil) }
  scope :for_shop, ->(shop) { where(shop_id: [nil, shop.id]) }
end
