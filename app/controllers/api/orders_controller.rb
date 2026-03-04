# frozen_string_literal: true

module Api
  class OrdersController < BaseController
    def index
      pagy, orders = pagy(:offset, Order)

      render json: {
        data: OrderSerializer.new(
          orders.includes(:order_items, :shop, :user)
        ).serializable_hash,
        pagination: pagy.data_hash
      }
    end

    def show
      order = Order.find(params[:id])

      render json: OrderSerializer.new(order).serializable_hash
    end

    def create
      result = OrderCreateService.call(params: order_params, user: current_user, company: current_company)

      if result.success?
        render json: OrderSerializer.new(result.data).serializable_hash, status: :created
      else
        render json: { error: result.data }, status: result.status
      end
    end

    private

    def order_params
      params.require(:order).permit(:shop_id, items: %i[product_id quantity])
    end
  end
end
