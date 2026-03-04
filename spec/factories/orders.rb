FactoryBot.define do
  factory :order do
    shop
    user
    status { "pending" }

    trait :with_items do
      after(:build) do |order|
        product = create(:product)
        order.order_items.build(
          product: product,
          quantity: 2,
          unit_price: product.price
        )
      end
    end
  end
end
