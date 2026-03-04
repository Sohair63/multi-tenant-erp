class Company < ApplicationRecord
  # Maintain a dedicated connection to the main database so Company
  # queries work even when ActiveRecord::Base is switched to a tenant DB
  establish_connection Rails.configuration.database_configuration[Rails.env]

  validates :name, presence: true
  validates :subdomain, presence: true, uniqueness: true
  validates :database_name, presence: true, uniqueness: true

  scope :active, -> { where(active: true) }
end
