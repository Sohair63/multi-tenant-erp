# frozen_string_literal: true

class ExternalOrderReporter < ApplicationService
  EXTERNAL_API_URL = "https://api.external-erp.example.com/orders"
  API_KEY = ENV.fetch("EXTERNAL_API_KEY", "demo-api-key-12345")

  class ReportingError < StandardError; end

  attr_reader :order

  def initialize(order)
    @order = order
  end

  def call
    response = post_to_external_api
    handle_response(response)
    mark_as_reported

    Result.new(order)
  rescue HttpClient::ConnectionError => e
    raise ReportingError, e.message
  end

  private

  def post_to_external_api
    HttpClient.post(EXTERNAL_API_URL, body: build_payload, headers: { "Authorization" => "Bearer #{API_KEY}" })
  end

  def handle_response(response)
    case response.code.to_i
    when 200..299 then response
    when 400..499 then raise ReportingError, "Client error (#{response.code}): #{response.body}"
    else raise ReportingError, "Server error (#{response.code}): #{response.body}"
    end
  end

  def mark_as_reported
    order.update!(reported_to_external: true, reported_at: Time.current)
  end

  def build_payload
    {
      external_reference: "ORD-#{order.id}",
      status: order.status,
      total_amount: order.total_amount.to_f,
      currency: "USD",
      placed_at: order.created_at.iso8601,
      shop: { id: order.shop_id, name: order.shop.name },
      items: order.order_items.includes(:product).map do |item|
        {
          sku: item.product.sku,
          name: item.product.name,
          quantity: item.quantity,
          unit_price: item.unit_price.to_f,
          line_total: (item.quantity * item.unit_price).to_f
        }
      end
    }
  end
end
