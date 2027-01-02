# frozen_string_literal: true

require "rails_helper"

# 接続に失敗したときの動き。libSQL サーバーは使わない
RSpec.describe "Turso::Adapterの接続" do
  # 接続できない DB なので、テスト用のトランザクションでは包まない
  self.use_transactional_tests = false

  before do
    stub_const("TursoUnreachableRecord", Class.new(ApplicationRecord) { self.abstract_class = true })
    TursoUnreachableRecord.establish_connection(adapter: "turso", database: "http://127.0.0.1:#{unused_port}")
  end

  after { TursoUnreachableRecord.remove_connection }

  def unused_port
    server = TCPServer.new("127.0.0.1", 0)
    server.addr[1]
  ensure
    server.close
  end

  context "サーバーに接続できない場合" do
    it "再接続を繰り返さず、ConnectionFailedにする" do
      expect { TursoUnreachableRecord.connection_pool.with_connection { |connection| connection.select_value("SELECT 1") } }
        .to raise_error(ActiveRecord::ConnectionFailed, /接続できません/)
    end
  end
end
