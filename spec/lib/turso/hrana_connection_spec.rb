# frozen_string_literal: true

require "rails_helper"
require_relative "../../../lib/turso/hrana_connection"

RSpec.describe Turso::HranaConnection do
  let(:connection) { described_class.new(url: "libsql://db.example.com", auth_token: "token") }
  let(:client) { instance_double(Turso::HranaClient, close: nil) }
  let(:ok) { {"type" => "ok", "response" => {}} }

  before { allow(Turso::HranaClient).to receive(:new).and_return(client) }

  def error(code)
    {"type" => "error", "error" => {"code" => code, "message" => "failed"}}
  end

  def respond(*results, baton: nil)
    {"baton" => baton, "base_url" => nil, "results" => results}
  end

  def begin_transaction
    allow(client).to receive(:post).and_return(respond(ok, ok, baton: "baton1"))
    connection.execute("BEGIN IMMEDIATE TRANSACTION")
  end

  it "エラーコードに応じた例外にすること" do
    {"SQLITE_BUSY" => Turso::BusyError, "STREAM_EXPIRED" => Turso::ConnectionError, "SQLITE_ERROR" => Turso::Error}.each do |code, error_class|
      allow(client).to receive(:post).and_return(respond(ok, error(code), ok))

      expect { connection.execute("SELECT 1") }.to raise_error(an_instance_of(error_class))
    end
  end

  it "バイナリの値を blob として送ること" do
    statement = {sql: "SELECT ?", args: [{type: "blob", base64: "/w=="}]}
    allow(client).to receive(:post).with(hash_including(requests: include(hash_including(stmt: statement))), any_args).and_return(respond(ok, ok, ok))

    expect { connection.execute("SELECT ?", [ActiveModel::Type::Binary::Data.new("\xFF".b)]) }.not_to raise_error
  end

  describe "トランザクション" do
    it "開始に失敗したら、次の文はトランザクションの外で実行すること" do
      allow(client).to receive(:post).and_return(respond(ok, error("SQLITE_BUSY"), baton: "baton1"))
      expect { connection.execute("BEGIN") }.to raise_error(Turso::BusyError)

      allow(client).to receive(:post).with(hash_including(baton: nil), any_args).and_return(respond(ok, ok, ok))
      connection.execute("SELECT 1")
    end

    it "入れ子では開始できないこと" do
      begin_transaction

      expect { connection.execute("BEGIN") }.to raise_error(Turso::Error, /within a transaction/)
    end

    it "通信に失敗したら、続く文を実行せずに例外にすること" do
      begin_transaction
      expect(client).to receive(:post).once.and_raise(Turso::ConnectionError)

      2.times { expect { connection.execute("DELETE FROM tasks") }.to raise_error(Turso::ConnectionError) }
    end

    it "取り消しの通信に失敗しても例外にしないこと" do
      begin_transaction
      allow(client).to receive(:post).and_raise(Turso::ConnectionError)

      expect { connection.execute("ROLLBACK TRANSACTION") }.not_to raise_error
    end

    it "切断の通信に失敗しても閉じた状態になること" do
      begin_transaction
      allow(client).to receive(:post).and_raise(Turso::ConnectionError)
      connection.close

      expect(connection).to be_closed
    end
  end
end
