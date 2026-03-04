# frozen_string_literal: true

class ProductSyncJob < ApplicationJob
  queue_as :default

  def perform
    Company.active.find_each do |company|
      sync_company(company)
    end
  end

  private

  def sync_company(company)
    csv_path = csv_path_for(company)

    unless File.exist?(csv_path)
      Rails.logger.info("[ProductSyncJob] No CSV found for #{company.subdomain}, skipping.")
      return
    end

    Tenant.switch(company) do
      result = ProductCsvImporter.call(csv_path)
      Rails.logger.info("[ProductSyncJob] #{company.subdomain}: #{result.data.inspect}")
    end
  rescue CsvReader::FileNotFoundError => e
    Rails.logger.error("[ProductSyncJob] Failed for #{company.subdomain}: #{e.message}")
  end

  def csv_path_for(company)
    Rails.root.join("data", "csv", "#{company.subdomain}_products.csv").to_s
  end
end
