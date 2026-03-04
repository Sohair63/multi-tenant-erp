module Api
  class SessionsController < ApplicationController
    skip_before_action :verify_authenticity_token, raise: false

    def create
      result = LoginService.new(**login_params.to_h.symbolize_keys).call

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
