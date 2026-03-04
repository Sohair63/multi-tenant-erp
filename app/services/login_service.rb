# frozen_string_literal: true

class LoginService < ApplicationService
  attr_reader :email, :password, :subdomain

  def initialize(email:, password:, subdomain:)
    @email = email
    @password = password
    @subdomain = subdomain
  end

  def call
    company = find_company
    return Result.new("Company not found", status: :unauthorized) unless company

    Tenant.switch(company) do
      authenticate_user(company)
    end
  end

  private

  def find_company
    Company.active.find_by(subdomain: subdomain)
  end

  def authenticate_user(company)
    user = User.find_by(email: email)

    if user&.authenticate(password)
      token = generate_token(user, company)
      login_data = OpenStruct.new(token: token, user: user, company: company)
      Result.new(login_data)
    else
      Result.new("Invalid email or password", status: :unauthorized)
    end
  end

  def generate_token(user, company)
    JsonWebToken.encode(user_id: user.id, company_id: company.id)
  end
end
