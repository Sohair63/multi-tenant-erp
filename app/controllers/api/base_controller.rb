module Api
  class BaseController < ApplicationController
    include Authenticatable

    before_action :authenticate_user!

    after_action :reset_tenant

    private

    def reset_tenant
      Tenant.reset!
    end
  end
end
