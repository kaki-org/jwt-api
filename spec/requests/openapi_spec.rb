# frozen_string_literal: true

require "rails_helper"

# API仕様の正本(apidoc/openapi.yaml)と実装がずれていないかを検証する
RSpec.describe "OpenAPI定義" do
  let(:document) { YAML.load_file(Rails.root.join("apidoc/openapi.yaml")) }
  let(:schemas) { document["components"]["schemas"] }
  let(:login_responses) { document.dig("paths", "/api/v1/auth_token", "post", "responses") }
  let(:http_methods) { %w[get put post delete patch] }

  # OpenAPIに書かれた "METHOD パス" の一覧
  def documented_operations
    document["paths"].flat_map do |path, item|
      item.keys.intersection(http_methods).map { |method| "#{method.upcase} #{path}" }
    end
  end

  # routes.rbで定義した "METHOD パス" の一覧(/api 配下のみ。パスパラメータは {id} 形式に揃える)
  def routed_operations
    Rails.application.routes.routes.filter_map do |route|
      path = route.path.spec.to_s.delete_suffix("(.:format)").gsub(/:(\w+)/, '{\1}')
      "#{route.verb} #{path}" if path.start_with?("/api/")
    end
  end

  it "パスとメソッドが実際のルートと一致する" do
    expect(documented_operations).to match_array(routed_operations.uniq)
  end

  context "ログインに成功した場合" do
    before { login({auth: {email: active_user.email, password: "password"}}) }

    it "レスポンスのキーがスキーマと一致する" do
      expect(response).to have_http_status(:ok)
      expect(res_body.keys).to match_array(schemas["LoginResponse"]["properties"].keys)
      expect(res_body["user"].keys).to match_array(schemas["User"]["properties"].keys)
    end
  end

  context "プロジェクト一覧を取得した場合" do
    before { projects_api(active_user.encode_access_token.token) }

    it "レスポンスのキーがスキーマと一致する" do
      expect(response).to have_http_status(:ok)
      expect(res_body.first.keys).to match_array(schemas["Project"]["properties"].keys)
    end
  end

  context "authパラメータが無い場合" do
    before { login({}) }

    it "返したステータスが定義に記載されている" do
      expect(response).to have_http_status(:bad_request)
      expect(login_responses).to have_key("400")
    end
  end
end
