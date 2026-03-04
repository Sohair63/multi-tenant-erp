FactoryBot.define do
  factory :order_item do
    order
    product
    quantity { 1 }
    unit_price { product&.price || 9.99 }
  end
end
