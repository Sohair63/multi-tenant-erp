# frozen_string_literal: true

company = Tenant.current

puts "  Seeding products..."

subdomain = company.subdomain.upcase
main_shop = Shop.find_by!(name: "#{company.name} - Main Store")

master_products = [
  { sku: "#{subdomain}-M001", name: "Standard Widget", price: 19.99, description: "A standard widget" },
  { sku: "#{subdomain}-M002", name: "Premium Widget", price: 39.99, description: "A premium widget" },
  { sku: "#{subdomain}-M003", name: "Basic Gadget", price: 9.99, description: "A basic gadget" }
]

master_products.each do |attrs|
  Product.find_or_create_by!(sku: attrs[:sku]) do |p|
    p.name = attrs[:name]
    p.price = attrs[:price]
    p.description = attrs[:description]
  end
end

Product.find_or_create_by!(sku: "#{subdomain}-S001") do |p|
  p.name = "Shop Exclusive Item"
  p.price = 29.99
  p.description = "Available only at Main Store"
  p.shop = main_shop
end

master_count = Product.master_catalog.count
shop_count = Product.where.not(shop_id: nil).count
puts "  Created #{Product.count} products (#{master_count} master, #{shop_count} shop-specific)"
