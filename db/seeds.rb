puts "=== Seeding Main Database ==="

companies_data = [
  { name: "Acme Corporation", subdomain: "acme", database_name: "tenant_acme_#{Rails.env}" },
  { name: "Globex Industries", subdomain: "globex", database_name: "tenant_globex_#{Rails.env}" }
]

companies_data.each do |attrs|
  Company.find_or_create_by!(subdomain: attrs[:subdomain]) do |c|
    c.name = attrs[:name]
    c.database_name = attrs[:database_name]
  end
end

puts "Created #{Company.count} companies"

# Load companies before switching tenants
companies = Company.active.to_a

companies.each do |company|
  puts "\n=== Setting up tenant: #{company.name} ==="

  # Create tenant database
  begin
    conn = ActiveRecord::Base.connection
    conn.execute(
      "CREATE DATABASE #{conn.quote_column_name(company.database_name)}
       ENCODING 'unicode' TEMPLATE template0"
    )
    puts "  Created database: #{company.database_name}"
  rescue ActiveRecord::StatementInvalid => e
    raise unless e.message.include?("already exists")

    puts "  Database #{company.database_name} already exists"
  end

  # Migrate and seed inside tenant scope
  Tenant.switch(company) do
    ActiveRecord::MigrationContext.new(Rails.root.join("db/tenant_migrate")).migrate
    puts "  Migrations complete"

    # Reset column info after migration
    [User, Shop, Product, Order, OrderItem].each(&:reset_column_information)

    seed_tenant_data(company)
  end
end

puts "\n=== Seeding Complete ==="

BEGIN {
  def seed_tenant_data(company)
    # Users
    User.find_or_create_by!(email: "admin@#{company.subdomain}.com") do |u|
      u.name = "Admin User"
      u.password = "password123"
      u.role = "admin"
    end

    manager = User.find_or_create_by!(email: "manager@#{company.subdomain}.com") do |u|
      u.name = "Shop Manager"
      u.password = "password123"
      u.role = "manager"
    end

    User.find_or_create_by!(email: "staff@#{company.subdomain}.com") do |u|
      u.name = "Staff Member"
      u.password = "password123"
      u.role = "staff"
    end

    puts "  Created #{User.count} users"

    # Shops
    main_shop = Shop.find_or_create_by!(name: "#{company.name} - Main Store") do |s|
      s.address = "123 Main Street"
      s.phone = "555-0100"
    end

    Shop.find_or_create_by!(name: "#{company.name} - Branch") do |s|
      s.address = "456 Branch Avenue"
      s.phone = "555-0200"
    end

    puts "  Created #{Shop.count} shops"

    # Master catalog products (no shop)
    master_products = [
      { sku: "#{company.subdomain.upcase}-M001", name: "Standard Widget", price: 19.99,
        description: "A standard widget" },
      { sku: "#{company.subdomain.upcase}-M002", name: "Premium Widget", price: 39.99,
        description: "A premium widget" },
      { sku: "#{company.subdomain.upcase}-M003", name: "Basic Gadget", price: 9.99,
        description: "A basic gadget" }
    ]

    master_products.each do |attrs|
      Product.find_or_create_by!(sku: attrs[:sku]) do |p|
        p.name = attrs[:name]
        p.price = attrs[:price]
        p.description = attrs[:description]
      end
    end

    # Shop-specific product
    Product.find_or_create_by!(sku: "#{company.subdomain.upcase}-S001") do |p|
      p.name = "Shop Exclusive Item"
      p.price = 29.99
      p.description = "Available only at Main Store"
      p.shop = main_shop
    end

    master_count = Product.master_catalog.count
    shop_count = Product.where.not(shop_id: nil).count
    puts "  Created #{Product.count} products (#{master_count} master, #{shop_count} shop-specific)"

    # Sample order
    products = Product.for_shop(main_shop).limit(2)
    order = Order.create!(shop: main_shop, user: manager) do |o|
      products.each do |product|
        o.order_items.build(product: product, quantity: 2, unit_price: product.price)
      end
    end

    puts "  Created #{Order.count} orders (total: $#{order.total_amount})"
  end
}
