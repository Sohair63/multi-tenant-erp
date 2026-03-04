module Api
  class SessionsController < ApplicationController
    skip_before_action :verify_authenticity_token, raise: false

    def create
      company = Company.active.find_by(subdomain: login_params[:subdomain])
      unless company
        render json: { error: "Company not found" }, status: :unauthorized
        return
      end

      Tenant.switch(company) do
        user = User.find_by(email: login_params[:email])

        if user&.authenticate(login_params[:password])
          token = JwtService.encode(user_id: user.id, company_id: company.id)
          render json: {
            token: token,
            user: { id: user.id, email: user.email, name: user.name, role: user.role },
            company: { id: company.id, name: company.name, subdomain: company.subdomain }
          }
        else
          render json: { error: "Invalid email or password" }, status: :unauthorized
        end
      end
    end

    private

    def login_params
      params.require(:session).permit(:email, :password, :subdomain)
    end
  end
end
