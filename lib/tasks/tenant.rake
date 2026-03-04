namespace :tenant do
  desc "Create database for a specific company (COMPANY_ID=1)"
  task create: :environment do
    company = Company.find(ENV.fetch("COMPANY_ID"))
    create_tenant_database(company)
    puts "Created database: #{company.database_name}"
  end

  desc "Create databases for all active companies"
  task create_all: :environment do
    Company.active.find_each do |company|
      create_tenant_database(company)
      puts "Created database: #{company.database_name}"
    end
  end

  desc "Run migrations for all tenant databases"
  task migrate: :environment do
    companies = Company.active.to_a
    companies.each do |company|
      migrate_tenant(company)
      puts "Migrated: #{company.database_name}"
    end
  end

  desc "Drop database for a specific company (COMPANY_ID=1)"
  task drop: :environment do
    company = Company.find(ENV.fetch("COMPANY_ID"))
    drop_tenant_database(company)
    puts "Dropped database: #{company.database_name}"
  end

  desc "Drop and recreate all tenant databases, then migrate"
  task reset: :environment do
    companies = Company.active.to_a
    companies.each do |company|
      drop_tenant_database(company) rescue nil # rubocop:disable Style/RescueModifier
      create_tenant_database(company)
      migrate_tenant(company)
      puts "Reset: #{company.database_name}"
    end
  end

  def create_tenant_database(company)
    conn = ActiveRecord::Base.connection
    conn.execute(
      "CREATE DATABASE #{conn.quote_column_name(company.database_name)}
       ENCODING 'unicode' TEMPLATE template0"
    )
  rescue ActiveRecord::StatementInvalid => e
    raise unless e.message.include?("already exists")

    puts "Database #{company.database_name} already exists, skipping."
  end

  def drop_tenant_database(company)
    conn = ActiveRecord::Base.connection
    conn.execute(
      "DROP DATABASE IF EXISTS #{conn.quote_column_name(company.database_name)}"
    )
  end

  def migrate_tenant(company)
    Tenant.switch(company) do
      ActiveRecord::MigrationContext.new(
        Rails.root.join("db/tenant_migrate")
      ).migrate
    end
  end
end
