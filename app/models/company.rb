class Company < ApplicationRecord
  validates :name, presence: true
  validates :subdomain, presence: true, uniqueness: true
  validates :database_name, presence: true, uniqueness: true

  scope :active, -> { where(active: true) }
end
