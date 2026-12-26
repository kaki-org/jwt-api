# frozen_string_literal: true

require "rails_helper"

RSpec.describe "Cors" do
  let(:host) { (ENV["API_DOMAIN"].presence || "localhost:3000").sub(%r{\A.*://}, "") }

  def allowed_origin_for(origin)
    get rails_health_check_path, headers: {Origin: origin}
    response.headers["Access-Control-Allow-Origin"]
  end

  describe "許可するorigin" do
    context "スキームまで一致する場合" do
      it "許可される" do
        expect(allowed_origin_for("http://#{host}")).to eq("http://#{host}")
      end
    end

    context "ホストが同じでスキームが異なる場合" do
      it "許可されない" do
        expect(allowed_origin_for("https://#{host}")).to be_nil
      end
    end
  end
end
