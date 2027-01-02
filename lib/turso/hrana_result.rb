# frozen_string_literal: true

require_relative "errors"
require_relative "hrana_value"

module Turso
  # 1 つの文の実行結果
  HranaResult = Struct.new(:columns, :decltypes, :rows, :affected_rows) do
    class << self
      def empty
        new([], [], [], 0)
      end

      # サーバーの応答から作る。エラーの応答なら例外にする
      def parse(response)
        raise error_class(response["error"]["code"].to_s), response["error"]["message"] if response["type"] == "error"

        result = response.dig("response", "result")
        result ? build(**result.symbolize_keys.slice(:cols, :rows, :affected_row_count)) : empty
      end

      private

      def build(cols:, rows:, affected_row_count:)
        values = rows.map { |row| row.map { |value| HranaValue.decode(value) } }
        new(cols.pluck("name"), cols.pluck("decltype"), values, affected_row_count.to_i)
      end

      def error_class(code)
        case code
        when /\ASQLITE_BUSY/ then BusyError
        when /STREAM|TRANSACTION_TIMEOUT/ then ConnectionError
        else Error
        end
      end
    end
  end
end
