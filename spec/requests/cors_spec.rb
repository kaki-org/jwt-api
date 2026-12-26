# frozen_string_literal: true

require "rails_helper"

RSpec.describe "Cors" do
  let(:allowed_origin) { BootSettings.cors_origin(ENV["API_DOMAIN"]) }
  let(:other_scheme_origin) do
    scheme, host = allowed_origin.split("://")
    "#{(scheme == "https") ? "http" : "https"}://#{host}"
  end

  def allowed_origin_for(origin)
    get rails_health_check_path, headers: {Origin: origin}
    response.headers["Access-Control-Allow-Origin"]
  end

  describe "許可するorigin" do
    context "スキームまで一致する場合" do
      it "許可される" do
        expect(allowed_origin_for(allowed_origin)).to eq(allowed_origin)
      end
    end

    context "ホストが同じでスキームが異なる場合" do
      it "許可されない" do
        expect(allowed_origin_for(other_scheme_origin)).to be_nil
      end
    end
  end
end
