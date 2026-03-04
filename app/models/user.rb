class User < TenantRecord
  has_secure_password

  has_many :orders, dependent: :restrict_with_error

  validates :email, presence: true, uniqueness: true, format: { with: URI::MailTo::EMAIL_REGEXP }
  validates :name, presence: true
  validates :role, presence: true, inclusion: { in: %w[admin manager staff] }
end
