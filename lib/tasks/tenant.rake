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
    Company.active.find_each do |company|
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
    Company.active.find_each do |company|
      drop_tenant_database(company) rescue nil
      create_tenant_database(company)
      migrate_tenant(company)
      puts "Reset: #{company.database_name}"
    end
  end

  def create_tenant_database(company)
    config = ActiveRecord::Base.connection_db_config.configuration_hash
    ActiveRecord::Base.connection.execute(
      "CREATE DATABASE #{ActiveRecord::Base.connection.quote_column_name(company.database_name)}
       ENCODING '#{config[:encoding] || 'unicode'}'
       TEMPLATE template0"
    )
  rescue ActiveRecord::StatementInvalid => e
    raise unless e.message.include?("already exists")

    puts "Database #{company.database_name} already exists, skipping."
  end

  def drop_tenant_database(company)
    ActiveRecord::Base.connection.execute(
      "DROP DATABASE IF EXISTS #{ActiveRecord::Base.connection.quote_column_name(company.database_name)}"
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
