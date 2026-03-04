class TenantRecord < ActiveRecord::Base
  self.abstract_class = true

  def self.connection_db_config
    tenant = Tenant.current
    raise Tenant::NotSetError, "Tenant has not been set for this request" unless tenant

    db_config = ActiveRecord::Base.connection_db_config
    config_hash = db_config.configuration_hash.merge(database: tenant.database_name)

    ActiveRecord::DatabaseConfigurations::HashConfig.new(
      db_config.env_name,
      "tenant",
      config_hash
    )
  end

  def self.connection_specification_name
    tenant = Tenant.current
    return "TenantRecord" unless tenant

    "tenant_#{tenant.id}"
  end
end
