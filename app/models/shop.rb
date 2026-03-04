class Shop < TenantRecord
  has_many :products, dependent: :destroy
  has_many :orders, dependent: :restrict_with_error

  validates :name, presence: true
end
