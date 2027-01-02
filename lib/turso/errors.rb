# frozen_string_literal: true

module Turso
  # SQL の実行エラー
  class Error < StandardError; end
  # 通信エラーや stream の失効。トランザクションは失われている
  class ConnectionError < Error; end
  # ほかの書き込みとの競合
  class BusyError < Error; end
end
