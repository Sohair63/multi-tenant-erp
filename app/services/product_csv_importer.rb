# frozen_string_literal: true

class ProductCsvImporter < ApplicationService
  attr_reader :reader

  def initialize(csv_path)
    @reader = CsvReader.new(file_path: csv_path)
  end

  def call
    rows = reader.rows
    existing_products = load_existing_products(rows)
    results = { created: 0, updated: 0, errors: [] }

    rows.each do |row|
      process_row(row, existing_products, results)
    end

    Rails.logger.info("[ProductCsvImporter] Import complete: #{results.inspect}")
    Result.new(results)
  end

  private

  def load_existing_products(rows)
    skus = rows.map { |row| row[:sku] }
    Product.where(sku: skus).index_by(&:sku)
  end

  def process_row(row, existing_products, results)
    product = existing_products[row[:sku]] || Product.new(sku: row[:sku])
    is_new = product.new_record?

    product.assign_attributes(
      name: row[:name],
      description: row[:description],
      price: row[:price]
    )

    if product.save
      is_new ? results[:created] += 1 : results[:updated] += 1
    else
      results[:errors] << { sku: row[:sku], errors: product.errors.full_messages }
    end
  end
end
