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
      order = Order.new(shop_id: order_params[:shop_id], user: current_user)

      ActiveRecord::Base.transaction do
        order_params[:items].each do |item|
          product = Product.find(item[:product_id])
          order.order_items.build(
            product: product,
            quantity: item[:quantity],
            unit_price: product.price
          )
        end

        order.save!
      end

      ReportOrderJob.perform_later(current_company.id, order.id)

      render json: OrderSerializer.new(order).serializable_hash, status: :created
    rescue ActiveRecord::RecordInvalid => e
      render json: { error: e.message }, status: :unprocessable_entity
    rescue ActiveRecord::RecordNotFound => e
      render json: { error: e.message }, status: :not_found
    end

    private

    def order_params
      params.require(:order).permit(:shop_id, items: %i[product_id quantity])
    end
  end
end
