# frozen_string_literal: true

require "rails_helper"
require_relative "../../../lib/turso/hrana_client"

RSpec.describe Turso::HranaClient do
  it "接続できないときは ConnectionError にすること" do
    server = TCPServer.new("127.0.0.1", 0)
    port = server.addr[1]
    server.close

    expect { described_class.new(url: "http://127.0.0.1:#{port}", auth_token: nil).post({}) }.to raise_error(Turso::ConnectionError, /接続できません/)
  end

  it "エラーの応答は ConnectionError にし、トークンを含めないこと" do
    response = Net::HTTPUnauthorized.new("1.1", "401", "Unauthorized")
    allow(response).to receive(:body).and_return("unauthorized")
    http = instance_double(Net::HTTP, address: "db.example.com", port: 443, post: response)
    allow(Net::HTTP).to receive(:start).and_return(http)

    expect { described_class.new(url: "libsql://db.example.com", auth_token: "secret").post({}) }.to raise_error(Turso::ConnectionError) { |e|
      expect(e.message).to include("HTTP 401")
      expect(e.message).not_to include("secret")
    }
  end

  it "libsql でも https でもない URL は受け付けないこと" do
    expect { described_class.new(url: "postgres://db.example.com", auth_token: nil) }.to raise_error(ArgumentError)
  end
end
