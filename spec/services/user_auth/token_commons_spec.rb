# frozen_string_literal: true

require "rails_helper"

RSpec.describe UserAuth::TokenCommons do
  let(:commons) { Class.new { include UserAuth::TokenCommons }.new }

  it "初期設定値は想定どおりか" do
    expect(commons.algorithm).to eq("HS256")
    expect(commons.secret_key).to eq(UserAuth.token_secret_signature_key)
    expect(commons.user_claim).to eq(:sub)
    expect(commons.header_fields).to eq({typ: "JWT", alg: "HS256"})
  end

  describe "#get_user_id_from" do
    it "キーがシンボルでも文字列でも値を返す" do
      expect(commons.get_user_id_from({sub: "id"})).to eq("id")
      expect(commons.get_user_id_from({"sub" => "id"})).to eq("id")
    end

    it "クレームが無い場合はnilを返す" do
      expect(commons.get_user_id_from({})).to be_nil
    end
  end

  describe "#encrypt_for" do
    it "user_idを平文で含まず、復号すると元の値に戻る" do
      encrypted = commons.encrypt_for(12_345)
      expect(encrypted).not_to include("12345")
      expect(commons.decrypt_for(encrypted)).to eq("12345")
    end

    it "user_idがnilの場合はnilを返す" do
      expect(commons.encrypt_for(nil)).to be_nil
    end
  end

  describe "#decrypt_for" do
    it "user_idがnilの場合はnilを返す" do
      expect(commons.decrypt_for(nil)).to be_nil
    end

    it "不正な値の場合はnilを返す" do
      expect(commons.decrypt_for("aaaaaa")).to be_nil
    end

    it "別の用途で暗号化された値の場合はnilを返す" do
      encrypted = commons.crypt.encrypt_and_sign("1", purpose: :other)
      expect(commons.decrypt_for(encrypted)).to be_nil
    end
  end
end
