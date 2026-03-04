class OrderItemSerializer
  include Alba::Resource

  attributes :id, :product_id, :quantity, :unit_price
end
