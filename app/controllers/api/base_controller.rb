# frozen_string_literal: true

module Api
  class BaseController < ApplicationController
    include Authenticatable
    include ExceptionHandler
    include Pagy::Method

    before_action :authenticate_user!

    after_action :reset_tenant

    private

    def reset_tenant
      Tenant.reset!
    end
  end
end
