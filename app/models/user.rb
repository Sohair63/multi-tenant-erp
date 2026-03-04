# frozen_string_literal: true

class User < TenantRecord
  USER_ROLES = %w[admin manager staff]

  has_secure_password

  has_many :orders, dependent: :restrict_with_error

  validates :email, presence: true, uniqueness: true, format: { with: URI::MailTo::EMAIL_REGEXP }
  validates :name, presence: true
  validates :role, presence: true, inclusion: { in: USER_ROLES }
end
