# frozen_string_literal: true

company = Tenant.current

puts "  Seeding orders..."

main_shop = Shop.find_by!(name: "#{company.name} - Main Store")
manager = User.find_by!(email: "manager@#{company.subdomain}.com")

products = Product.for_shop(main_shop).limit(2)
order = Order.create!(shop: main_shop, user: manager) do |o|
  products.each do |product|
    o.order_items.build(product: product, quantity: 2, unit_price: product.price)
  end
end

puts "  Created #{Order.count} orders (total: $#{order.total_amount})"
