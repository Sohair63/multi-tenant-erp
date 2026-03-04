# frozen_string_literal: true

class ReportOrderJob < ApplicationJob
  queue_as :default
  retry_on ExternalOrderReporter::ReportingError, wait: :polynomially_longer, attempts: 5

  def perform(company_id, order_id)
    company = Company.find(company_id)

    Tenant.switch(company) do
      order = Order.includes(:shop, order_items: :product).find(order_id)
      return if order.reported_to_external?

      ExternalOrderReporter.call(order)
    end
  end
end
