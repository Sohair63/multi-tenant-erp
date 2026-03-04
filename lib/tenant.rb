module Tenant
  class NotSetError < StandardError; end

  class << self
    def current
      Thread.current[:current_tenant]
    end

    def current=(company)
      Thread.current[:current_tenant] = company
      establish_connection_for(company) if company
    end

    def switch!(company)
      self.current = company
    end

    def switch(company)
      previous = current
      switch!(company)
      yield
    ensure
      switch!(previous)
    end

    def reset!
      Thread.current[:current_tenant] = nil
    end

    private

    def establish_connection_for(company)
      spec_name = "tenant_#{company.id}"

      unless ActiveRecord::Base.connection_handler.retrieve_connection_pool(spec_name, role: :writing)
        base_config = ActiveRecord::Base.connection_db_config
        config_hash = base_config.configuration_hash.merge(database: company.database_name)

        db_config = ActiveRecord::DatabaseConfigurations::HashConfig.new(
          base_config.env_name,
          spec_name,
          config_hash
        )

        ActiveRecord::Base.connection_handler.establish_connection(db_config, owner_name: spec_name)
      end
    end
  end
end
