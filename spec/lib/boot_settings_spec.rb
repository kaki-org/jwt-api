# frozen_string_literal: true

require "rails_helper"

RSpec.describe BootSettings do
  describe ".cors_origin" do
    context "スキーム付きの場合" do
      it "そのまま返す" do
        expect(described_class.cors_origin("http://front.example.com", production: true)).to eq("http://front.example.com")
      end
    end

    context "スキームが無い場合" do
      it "productionではhttpsを付ける" do
        expect(described_class.cors_origin("front.example.com", production: true)).to eq("https://front.example.com")
      end

      it "production以外ではhttpを付ける" do
        expect(described_class.cors_origin("front.example.com", production: false)).to eq("http://front.example.com")
      end
    end

    context "未設定の場合" do
      it "localhost:3000を使う" do
        expect(described_class.cors_origin(nil, production: false)).to eq("http://localhost:3000")
      end
    end

    context "空文字の場合" do
      it "localhostを補わず空文字のまま返す" do
        expect(described_class.cors_origin("", production: true)).to eq("")
      end
    end
  end

  describe ".jwt_base_url" do
    context "設定されている場合" do
      it "その値を返す" do
        expect(described_class.jwt_base_url("https://api.example.com", production: true)).to eq("https://api.example.com")
      end
    end

    context "未設定の場合" do
      it "productionでは例外になる" do
        expect { described_class.jwt_base_url(nil, production: true) }.to raise_error(/BASE_URL is required/)
        expect { described_class.jwt_base_url("", production: true) }.to raise_error(/BASE_URL is required/)
      end

      it "production以外では例外にならない" do
        expect(described_class.jwt_base_url(nil, production: false)).to be_nil
      end
    end
  end
end
