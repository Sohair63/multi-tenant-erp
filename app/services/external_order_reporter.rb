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
    response = report_to_external_api
    handle_response(response)
  end

  private

  def report_to_external_api
    uri = URI(EXTERNAL_API_URL)
    http = Net::HTTP.new(uri.host, uri.port)
    http.use_ssl = true
    http.open_timeout = 10
    http.read_timeout = 10

    request = Net::HTTP::Post.new(uri.path)
    request["Content-Type"] = "application/json"
    request["Authorization"] = "Bearer #{API_KEY}"
    request["X-Request-Id"] = SecureRandom.uuid
    request.body = build_payload.to_json

    http.request(request)
  rescue Net::OpenTimeout, Net::ReadTimeout, SocketError, Errno::ECONNREFUSED => e
    raise ReportingError, "Connection failed: #{e.message}"
  end

  def handle_response(response)
    case response.code.to_i
    when 200..299
      order.update!(reported_to_external: true, reported_at: Time.current)
      { success: true, status: response.code }
    when 400..499
      raise ReportingError, "Client error (#{response.code}): #{response.body}"
    else
      raise ReportingError, "Server error (#{response.code}): #{response.body}"
    end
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
