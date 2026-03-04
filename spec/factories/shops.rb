FactoryBot.define do
  factory :shop do
    name { Faker::Company.name + " Store" }
    address { Faker::Address.full_address }
    phone { Faker::PhoneNumber.phone_number }
  end
end
