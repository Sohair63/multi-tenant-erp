# frozen_string_literal: true

class Result
  attr_reader :data, :status, :meta

  def initialize(data, status: :ok, meta: {})
    @data = data
    @status = status
    @meta = meta
  end

  def success?
    status == :ok
  end

  alias valid? success?
end
