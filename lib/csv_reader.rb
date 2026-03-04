# frozen_string_literal: true

require "csv"

class CsvReader
  class FileNotFoundError < StandardError; end

  attr_reader :file_path

  def initialize(file_path:)
    @file_path = file_path
  end

  def each_row(&block)
    validate_file!
    CSV.foreach(file_path, headers: true, header_converters: :symbol, &block)
  end

  def rows
    rows = []
    each_row { |row| rows << row }
    rows
  end

  private

  def validate_file!
    raise FileNotFoundError, "CSV file not found: #{file_path}" unless File.exist?(file_path)
  end
end
