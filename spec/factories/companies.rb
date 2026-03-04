FactoryBot.define do
  factory :company do
    name { Faker::Company.name }
    sequence(:subdomain) { |n| "company#{n}" }
    sequence(:database_name) { |n| "tenant_company#{n}_test" }
    active { true }
  end
end
