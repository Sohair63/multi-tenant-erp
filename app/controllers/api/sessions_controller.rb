# frozen_string_literal: true

module Api
  class SessionsController < BaseController
    skip_before_action :authenticate_user!

    def create
      result = LoginService.call(**login_params.to_h.symbolize_keys)

      if result.success?
        render json: LoginSerializer.new(result.data).serializable_hash
      else
        render json: { error: result.data }, status: result.status
      end
    end

    private

    def login_params
      params.require(:session).permit(:email, :password, :subdomain)
    end
  end
end
