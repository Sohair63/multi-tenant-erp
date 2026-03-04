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
    dump_tenant_schema(companies.first) if companies.any?
  end

  desc "Dump tenant schema to db/tenant_schema.rb"
  task schema_dump: :environment do
    company = Company.active.first
    abort "No active company found. Run db:seed first." unless company
    dump_tenant_schema(company)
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
    dump_tenant_schema(companies.first) if companies.any?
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

  def dump_tenant_schema(company)
    schema_path = Rails.root.join("db/tenant_schema.rb")
    Tenant.switch(company) do
      File.open(schema_path, "w") do |f|
        ActiveRecord::SchemaDumper.dump(ActiveRecord::Base.connection_pool, f)
      end
    end
    puts "Dumped tenant schema to db/tenant_schema.rb"
  end
end

# Auto-run tenant migrations after db:migrate
Rake::Task["db:migrate"].enhance do
  Rake::Task["tenant:migrate"].invoke if Company.table_exists? && Company.active.exists?
rescue ActiveRecord::NoDatabaseError, ActiveRecord::StatementInvalid
  # Skip if database doesn't exist yet (e.g., during initial setup)
end

# Auto-dump tenant schema after db:schema:dump
Rake::Task["db:schema:dump"].enhance do
  Rake::Task["tenant:schema_dump"].invoke if Company.table_exists? && Company.active.exists?
rescue ActiveRecord::NoDatabaseError, ActiveRecord::StatementInvalid
  # Skip tenant schema dump if database doesn't exist yet
end
