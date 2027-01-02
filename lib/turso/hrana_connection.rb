# frozen_string_literal: true

require_relative "errors"
require_relative "hrana_client"
require_relative "hrana_result"
require_relative "hrana_value"

module Turso
  # Turso（libSQL）の SQL over HTTP（Hrana v2）で SQL を実行する
  #
  # サーバー側の接続（stream）は baton で識別する。トランザクションの間だけ baton を引き継いで同じ stream を使い、
  # それ以外は 1 リクエストごとに stream を閉じる。
  class HranaConnection
    LEADING_COMMENTS = %r{\A(?:\s+|/\*.*?\*/|--[^\n]*\n)*}m
    CLOSE = {type: "close"}.freeze
    private_constant :LEADING_COMMENTS, :CLOSE

    def initialize(url:, auth_token: nil)
      @client = HranaClient.new(url:, auth_token:)
      @foreign_keys = true
      @closed = false
      reset_stream
    end

    def closed?
      @closed
    end

    def execute(sql, binds = [])
      statement = sql.sub(LEADING_COMMENTS, "")
      case statement
      when /\ABEGIN\b/i then begin_transaction(sql)
      when /\A(?:COMMIT|END)\b/i then finish_transaction(sql)
      when /\AROLLBACK\b(?!\s+(?:TRANSACTION\s+)?TO\b)/i then rollback(sql)
      else
        result = run(request(sql, binds))
        remember_foreign_keys(statement)
        result
      end
    end

    # 複数の文を ; 区切りでまとめて実行する。結果は返さない
    def execute_batch(sql)
      run({type: "sequence", sql:})
      nil
    end

    # トランザクションの途中なら、サーバー側で取り消される
    def close
      pipeline([CLOSE]) if @baton
    rescue Error
      nil
    ensure
      reset_stream
      @client.close
      @closed = true
    end

    private

    def begin_transaction(sql)
      raise Error, "cannot start a transaction within a transaction" if @in_transaction

      result = pipeline([foreign_keys_request, request(sql)]).last
      @in_transaction = true
      result
    rescue Error
      reset_stream unless @in_transaction
      raise
    end

    # COMMIT が失敗しても stream は閉じる。サーバー側で取り消されるので、続く ROLLBACK は何もしない
    def finish_transaction(sql)
      ensure_stream
      pipeline([request(sql), CLOSE]).first
    ensure
      reset_stream
    end

    def rollback(sql)
      return HranaResult.empty unless @baton

      finish_transaction(sql)
    rescue ConnectionError
      # stream を失った時点でサーバー側では取り消されている
      HranaResult.empty
    ensure
      reset_stream
    end

    def run(request)
      return pipeline([foreign_keys_request, request, CLOSE])[1] unless @in_transaction

      ensure_stream
      pipeline([request]).first
    end

    # baton なしで送るとトランザクションの外で実行されてしまう
    def ensure_stream
      raise ConnectionError, "Turso のトランザクションが失われました" unless @baton
    end

    def request(sql, binds = [])
      {type: "execute", stmt: {sql:, args: binds.map { |value| HranaValue.encode(value) }}}
    end

    # 外部キー制約の設定は stream ごとなので、開くたびに送る
    def foreign_keys_request
      request("PRAGMA foreign_keys = #{@foreign_keys ? "ON" : "OFF"}")
    end

    # SQLite はトランザクション中の PRAGMA foreign_keys を無視する
    def remember_foreign_keys(statement)
      return if @in_transaction

      match = statement.match(/\APRAGMA\s+foreign_keys\s*=\s*(\w+)/i)
      @foreign_keys = %w[1 on true yes].include?(match[1].downcase) if match
    end

    def pipeline(requests)
      body = @client.post({baton: @baton, requests:}, base_url: @base_url)
      @baton = body["baton"]
      @base_url = body["base_url"] || @base_url
      body.fetch("results").map { |result| HranaResult.parse(result) }
    rescue ConnectionError
      @baton = nil
      raise
    end

    def reset_stream
      @baton = nil
      @base_url = nil
      @in_transaction = false
    end
  end
end
