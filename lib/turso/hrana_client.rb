# frozen_string_literal: true

require "json"
require "net/http"
require_relative "errors"

module Turso
  # Turso の /v2/pipeline に JSON を送る HTTP クライアント
  class HranaClient
    NETWORK_ERRORS = [SystemCallError, SocketError, IOError, Timeout::Error, OpenSSL::SSL::SSLError, Net::ProtocolError, JSON::ParserError].freeze
    private_constant :NETWORK_ERRORS

    def initialize(url:, auth_token:)
      @uri = parse_url(url)
      @headers = {"content-type" => "application/json"}
      @headers["authorization"] = "Bearer #{auth_token}" if auth_token.present?
    end

    # base_url: サーバーが応答で指定した、同じ stream の続きを送る先
    def post(payload, base_url: nil)
      response = http(base_url ? parse_url(base_url) : @uri).post("/v2/pipeline", JSON.generate(payload), @headers)
      raise ConnectionError, "Turso が HTTP #{response.code} を返しました: #{response.body.to_s.truncate(200)}" unless response.is_a?(Net::HTTPSuccess)

      JSON.parse(response.body)
    rescue *NETWORK_ERRORS => e
      close
      raise ConnectionError, "Turso に接続できません: #{e.class}: #{e.message}"
    end

    def close
      @http&.finish if @http&.started?
    ensure
      @http = nil
    end

    private

    def parse_url(url)
      uri = URI.parse(url.to_s.sub(/\Alibsql:/, "https:"))
      raise ArgumentError, "Turso の URL は libsql:// か https:// で始めてください" unless uri.is_a?(URI::HTTP) && uri.host

      uri
    end

    # TLS のハンドシェイクを毎回しないよう接続を使い回す。切れていれば Net::HTTP がつなぎ直す
    def http(uri)
      close if @http && [@http.address, @http.port] != [uri.host, uri.port]
      @http ||= Net::HTTP.start(uri.host, uri.port, use_ssl: uri.scheme == "https", keep_alive_timeout: 10, max_retries: 0, open_timeout: 10, read_timeout: 30)
    end
  end
end
