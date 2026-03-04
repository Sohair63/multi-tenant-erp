# frozen_string_literal: true

module Authenticatable
  extend ActiveSupport::Concern

  private

  def authenticate_user!
    token = extract_token
    payload = JsonWebToken.decode(token)

    if payload.nil?
      render json: { error: "Unauthorized" }, status: :unauthorized
      return
    end

    @current_company = Company.active.find_by(id: payload[:company_id])
    unless @current_company
      render json: { error: "Company not found or inactive" }, status: :unauthorized
      return
    end

    Tenant.switch!(@current_company)

    @current_user = User.find_by(id: payload[:user_id])
    unless @current_user
      render json: { error: "User not found" }, status: :unauthorized
    end
  end

  def current_user
    @current_user
  end

  def current_company
    @current_company
  end

  def extract_token
    header = request.headers["Authorization"]
    header&.split(" ")&.last
  end
end
