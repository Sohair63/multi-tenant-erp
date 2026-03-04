# frozen_string_literal: true

class TenantMigrationGenerator < Rails::Generators::NamedBase
  include Rails::Generators::Migration
  source_root File.expand_path("templates", __dir__)

  argument :attributes, type: :array, default: [], banner: "field[:type] field[:type]"

  def self.next_migration_number(_dirname)
    Time.now.utc.strftime("%Y%m%d%H%M%S")
  end

  def create_migration_file
    migration_template "migration.rb.erb", "db/tenant_migrate/#{file_name}.rb"
  end

  private

  def target_table_name
    # AddPhoneToUsers -> users, CreateComments -> comments, RemoveOldFromProducts -> products
    name.sub(/\A(Add|Remove|Rename).*?To/, "").sub(/\ACreate/, "").underscore.pluralize
  end
end
