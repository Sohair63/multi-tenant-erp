FactoryBot.define do
  factory :product do
    name { Faker::Commerce.product_name }
    sequence(:sku) { |n| "SKU-#{n.to_s.rjust(5, '0')}" }
    description { Faker::Lorem.sentence }
    price { Faker::Commerce.price(range: 1.0..999.99) }
    shop { nil }

    trait :shop_specific do
      shop
    end
  end
end
