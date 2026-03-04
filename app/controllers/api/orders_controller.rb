module Api
  class OrdersController < BaseController
    def index
      orders = Order.includes(:order_items, :shop, :user).order(created_at: :desc)
      render json: orders.map { |order| serialize_order(order) }
    end

    def show
      order = Order.includes(:order_items).find(params[:id])
      render json: serialize_order(order)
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

      render json: serialize_order(order), status: :created
    rescue ActiveRecord::RecordInvalid => e
      render json: { error: e.message }, status: :unprocessable_entity
    rescue ActiveRecord::RecordNotFound => e
      render json: { error: e.message }, status: :not_found
    end

    private

    def order_params
      params.require(:order).permit(:shop_id, items: %i[product_id quantity])
    end

    def serialize_order(order)
      {
        id: order.id,
        status: order.status,
        total_amount: order.total_amount,
        reported_to_external: order.reported_to_external,
        shop: { id: order.shop_id, name: order.shop.name },
        user: { id: order.user_id, name: order.user.name },
        items: order.order_items.map do |item|
          {
            id: item.id,
            product_id: item.product_id,
            quantity: item.quantity,
            unit_price: item.unit_price
          }
        end,
        created_at: order.created_at
      }
    end
  end
end
