# frozen_string_literal: true

require "active_record/connection_adapters/sqlite3_adapter"
require_relative "hrana_connection"

module Turso
  # Turso（libSQL）に HTTP で接続する Active Record アダプタ
  #
  # SQL の組み立てやスキーマの読み取りは sqlite3 アダプタをそのまま使い、SQL を実行する部分だけを差し替える。
  # database.yml では database に libsql:// の URL、auth_token にトークンを指定する。
  class Adapter < ActiveRecord::ConnectionAdapters::SQLite3Adapter
    class << self
      def new_client(config)
        HranaConnection.new(url: config[:turso_url], auth_token: config[:auth_token])
      end

      def dbconsole(...)
        raise NotImplementedError, "turso db shell を使ってください"
      end
    end

    def initialize(config, ...)
      config = config.symbolize_keys
      # 親クラスは database をファイルのパスとして展開するので、URL は別のキーで渡す
      super(config.merge(turso_url: config[:database], database: ":memory:"), ...)
    end

    def database_exists?
      true
    end

    def supports_concurrent_connections?
      true
    end

    # 接続の設定中にも呼ばれる。再接続して再試行する query_value を使うと、接続できないときに再接続が終わらない
    def get_database_version
      with_raw_connection(materialize_transactions: false) do |connection|
        Version.new(connection.execute("SELECT sqlite_version(*)").rows.first.first)
      end
    end

    def encoding
      query_value("PRAGMA encoding")
    end

    # fork した子プロセスで親の接続を閉じないよう、参照だけを捨てる
    def discard!
      super
      @raw_connection = nil
    end

    private

    def reconnect
      @raw_connection&.close
      connect
    end

    # journal_mode などのサーバー側の設定は Turso が管理する。外部キー制約は HranaConnection が有効にする
    def configure_connection
      check_version
    end

    # カラムの変更は一時テーブルを経由するが、Turso は一時テーブルを作れないので通常のテーブルを使う
    def copy_table(from, to, options = {}, &)
      super(from, to, options.except(:temporary), &)
    end

    def perform_query(raw_connection, sql, _binds, type_casted_binds, prepare:, notification_payload:, batch: false)
      result =
        if batch
          raw_connection.execute_batch(sql)
          ActiveRecord::Result.empty(affected_rows: 0)
        else
          build_result(raw_connection.execute(sql, type_casted_binds || []))
        end
      verified!

      notification_payload[:affected_rows] = result.affected_rows
      notification_payload[:row_count] = result.length
      result
    end

    def build_result(result)
      return ActiveRecord::Result.empty(affected_rows: result.affected_rows) if result.columns.empty?

      types = result.decltypes.map { |decltype| type_map.lookup(decltype) }
      ActiveRecord::Result.new(result.columns, result.rows, types, affected_rows: result.affected_rows)
    end

    def translate_exception(exception, message:, sql:, binds:)
      case exception
      when ConnectionError
        ActiveRecord::ConnectionFailed.new(message, sql:, binds:, connection_pool: @pool)
      when BusyError
        ActiveRecord::StatementTimeout.new(message, sql:, binds:, connection_pool: @pool)
      else
        super
      end
    end
  end

  ActiveRecord::Type.register(:integer, ActiveRecord::ConnectionAdapters::SQLite3Adapter::SQLite3Integer, adapter: :turso)
end
