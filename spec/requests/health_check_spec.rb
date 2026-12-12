# frozen_string_literal: true

require "rails_helper"

RSpec.describe "HealthCheck" do
  describe "GET /up" do
    context "X-Requested-With ヘッダーが無い場合" do
      it "200 を返す" do
        # ヘッダー無しで叩く監視ツールを再現するため、意図的に xhr: true を付けない
        get rails_health_check_path
        expect(response).to have_http_status(:ok)
      end
    end
  end
end
