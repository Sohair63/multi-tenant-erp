module Api
  class OrdersController < BaseController
    def index
      orders = Order.includes(:order_items, :shop, :user).order(created_at: :desc)
      render json: OrderSerializer.new(orders).serializable_hash
    end

    def show
      order = Order.includes(:order_items).find(params[:id])
      render json: OrderSerializer.new(order).serializable_hash
    end

    def create
      result = OrderCreateService.new(params: order_params, user: current_user, company: current_company).call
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
