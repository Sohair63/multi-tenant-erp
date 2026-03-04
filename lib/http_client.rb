# frozen_string_literal: true

class HttpClient
  class ConnectionError < StandardError; end

  DEFAULT_TIMEOUT = 10

  class << self
    def post(url, body:, headers: {})
      request(url, Net::HTTP::Post, body: body, headers: headers)
    end

    def get(url, headers: {})
      request(url, Net::HTTP::Get, headers: headers)
    end

    private

    def request(url, method_class, body: nil, headers: {})
      uri = URI(url)
      http = build_http(uri)

      req = method_class.new(uri.path.presence || "/")
      default_headers.merge(headers).each { |key, value| req[key] = value }
      req.body = body.to_json if body

      http.request(req)
    rescue Net::OpenTimeout, Net::ReadTimeout, SocketError, Errno::ECONNREFUSED => e
      raise ConnectionError, "Connection failed: #{e.message}"
    end

    def build_http(uri)
      http = Net::HTTP.new(uri.host, uri.port)
      http.use_ssl = uri.scheme == "https"
      http.open_timeout = DEFAULT_TIMEOUT
      http.read_timeout = DEFAULT_TIMEOUT
      http
    end

    def default_headers
      {
        "Content-Type" => "application/json",
        "X-Request-Id" => SecureRandom.uuid
      }
    end
  end
end
