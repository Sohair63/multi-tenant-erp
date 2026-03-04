module Tenant
  class NotSetError < StandardError; end

  class << self
    def current
      Thread.current[:current_tenant]
    end

    def current=(company)
      Thread.current[:current_tenant] = company
    end

    def switch!(company)
      self.current = company
      establish_tenant_connection(company)
    end

    def switch(company)
      previous_db = ActiveRecord::Base.connection.current_database
      switch!(company)
      yield
    ensure
      self.current = nil
      restore_main_connection(previous_db)
    end

    def reset!
      self.current = nil
      main_config = Rails.configuration.database_configuration[Rails.env]
      ActiveRecord::Base.establish_connection(main_config)
    end

    private

    def establish_tenant_connection(company)
      main_config = ActiveRecord::Base.connection_db_config.configuration_hash
      tenant_config = main_config.merge(database: company.database_name)
      ActiveRecord::Base.establish_connection(tenant_config)
    end

    def restore_main_connection(database_name)
      main_config = ActiveRecord::Base.connection_db_config.configuration_hash
      ActiveRecord::Base.establish_connection(main_config.merge(database: database_name))
    end
  end
end
