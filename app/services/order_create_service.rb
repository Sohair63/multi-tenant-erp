# frozen_string_literal: true

class OrderCreateService < ApplicationService
  attr_reader :params, :user, :company

  def initialize(params:, user:, company:)
    @params = params
    @user = user
    @company = company
  end

  def call
    order = build_order
    save_with_items!(order)
    enqueue_report(order)

    Result.new(order)
  rescue ActiveRecord::RecordInvalid => e
    Result.new(e.message, status: :unprocessable_entity)
  rescue ActiveRecord::RecordNotFound => e
    Result.new(e.message, status: :not_found)
  end

  private

  def build_order
    Order.new(shop_id: params[:shop_id], user: user)
  end

  def save_with_items!(order)
    ActiveRecord::Base.transaction do
      params[:items].each do |item|
        product = Product.find(item[:product_id])
        order.order_items.build(
          product: product,
          quantity: item[:quantity],
          unit_price: product.price
        )
      end

      order.save!
    end
  end

  def enqueue_report(order)
    ReportOrderJob.perform_later(company.id, order.id)
  end
end
