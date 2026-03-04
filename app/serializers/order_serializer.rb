class OrderSerializer
  include Alba::Resource

  attributes :id, :status, :total_amount, :reported_to_external, :created_at

  one :shop, resource: ShopSerializer
  one :user, resource: UserSerializer
  many :order_items, key: :items, resource: OrderItemSerializer
end
