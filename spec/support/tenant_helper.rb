module TenantHelper
  TENANT_TEST_DB = "tenant_test_rspec".freeze

  def self.setup_tenant_database!
    @company = Company.find_or_create_by!(subdomain: "testco") do |c|
      c.name = "Test Company"
      c.database_name = TENANT_TEST_DB
    end

    conn = ActiveRecord::Base.connection
    conn.execute(
      "CREATE DATABASE #{conn.quote_column_name(TENANT_TEST_DB)}
       ENCODING 'unicode' TEMPLATE template0"
    )

    Tenant.switch(@company) do
      ActiveRecord::MigrationContext.new(Rails.root.join("db/tenant_migrate")).migrate
    end

    seed_request_test_data!
    @company
  rescue ActiveRecord::StatementInvalid => e
    raise unless e.message.include?("already exists")

    seed_request_test_data!
    @company
  end

  # Persistent data for request specs (committed, not rolled back)
  def self.seed_request_test_data!
    Tenant.switch(@company) do
      OrderItem.delete_all
      Order.delete_all
      Product.delete_all
      Shop.delete_all
      User.delete_all

      admin = User.create!(email: "test-admin@test.com", name: "Test Admin",
                           password: "password123", role: "admin")
      shop = Shop.create!(name: "Test Shop", address: "123 Test St", phone: "555-0001")
      p1 = Product.create!(sku: "TEST-M001", name: "Test Master Product", price: 19.99)
      Product.create!(sku: "TEST-M002", name: "Test Master Product 2", price: 29.99)
      Product.create!(sku: "TEST-S001", name: "Test Shop Product", price: 9.99, shop: shop)

      Order.create!(shop: shop, user: admin) do |o|
        o.order_items.build(product: p1, quantity: 2, unit_price: p1.price)
      end
    end
  end

  def self.teardown_tenant_database!
    Tenant.reset!

    main_conn = ActiveRecord::Base.connection
    main_conn.commit_db_transaction while main_conn.open_transactions > 0

    main_conn.execute(<<~SQL)
      SELECT pg_terminate_backend(pid)
      FROM pg_stat_activity
      WHERE datname = '#{TENANT_TEST_DB}' AND pid <> pg_backend_pid()
    SQL
    main_conn.execute("DROP DATABASE IF EXISTS #{main_conn.quote_column_name(TENANT_TEST_DB)}")
    Company.find_by(subdomain: "testco")&.destroy
  rescue ActiveRecord::StatementInvalid
    nil
  end

  def self.test_company
    @company
  end
end

RSpec.configure do |config|
  config.before(:suite) do
    TenantHelper.setup_tenant_database!
  end

  config.after(:suite) do
    TenantHelper.teardown_tenant_database!
  end

  # Wrap :tenant tests in a manual transaction on the tenant DB for isolation
  config.around(:each, :tenant) do |example|
    company = TenantHelper.test_company
    Tenant.switch(company) do
      ActiveRecord::Base.connection.begin_transaction(joinable: false)
      example.run
    ensure
      ActiveRecord::Base.connection.rollback_transaction if ActiveRecord::Base.connection.open_transactions > 0
    end
  end
end
