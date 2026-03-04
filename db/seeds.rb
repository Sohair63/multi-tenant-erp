# frozen_string_literal: true

puts "=== Seeding Main Database ==="

load Rails.root.join("db/seeds/companies.rb")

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

    [User, Shop, Product, Order, OrderItem].each(&:reset_column_information)

    load Rails.root.join("db/seeds/users.rb")
    load Rails.root.join("db/seeds/shops.rb")
    load Rails.root.join("db/seeds/products.rb")
    load Rails.root.join("db/seeds/orders.rb")
  end
end

# Dump tenant schema after seed so db/tenant_schema.rb stays in sync
if companies.any?
  Tenant.switch(companies.first) do
    schema_path = Rails.root.join("db/tenant_schema.rb")
    File.open(schema_path, "w") do |f|
      ActiveRecord::SchemaDumper.dump(ActiveRecord::Base.connection_pool, f)
    end
    puts "\nDumped tenant schema to db/tenant_schema.rb"
  end
end

puts "\n=== Seeding Complete ==="
