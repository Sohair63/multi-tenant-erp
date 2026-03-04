require "csv"

class ProductCsvImporter
  class ImportError < StandardError; end

  def initialize(csv_path)
    @csv_path = csv_path
  end

  def call
    validate_file!

    results = { created: 0, updated: 0, errors: [] }

    CSV.foreach(csv_path, headers: true, header_converters: :symbol) do |row|
      process_row(row, results)
    end

    Rails.logger.info("[ProductCsvImporter] Import complete: #{results.inspect}")
    results
  end

  private

  attr_reader :csv_path

  def validate_file!
    raise ImportError, "CSV file not found: #{csv_path}" unless File.exist?(csv_path)
  end

  def process_row(row, results)
    product = Product.find_or_initialize_by(sku: row[:sku])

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
