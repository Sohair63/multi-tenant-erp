module TenantScoped
  extend ActiveSupport::Concern

  included do
    before_action :set_current_tenant
    after_action :reset_current_tenant
  end

  private

  def set_current_tenant
    return unless current_company

    Tenant.switch!(current_company)
  end

  def reset_current_tenant
    Tenant.reset!
  end

  def current_company
    @current_company
  end
end
