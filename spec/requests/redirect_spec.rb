# frozen_string_literal: true

require "rails_helper"

RSpec.describe "Redirect" do
  describe "productionでherokuapp.comにアクセスした場合" do
    before do
      allow(Rails).to receive(:env).and_return(ActiveSupport::EnvironmentInquirer.new("production"))
      allow(ENV).to receive(:[]).and_call_original
      allow(ENV).to receive(:[]).with("BASE_URL").and_return(base_url)
      host! "jwt-v1-api.herokuapp.com"
      get api("/projects"), xhr: true
    end

    context "BASE_URLが別のホストの場合" do
      let(:base_url) { "https://api.example.com" }

      it "BASE_URLへ301リダイレクトする" do
        expect(response).to have_http_status(:moved_permanently)
        expect(response.location).to eq("https://api.example.com/api/v1/projects")
      end
    end

    context "BASE_URLが同じホストの場合" do
      let(:base_url) { "https://jwt-v1-api.herokuapp.com" }

      it "リダイレクトせずAPIが応答する" do
        expect(response).to have_http_status(:unauthorized)
      end
    end
  end
end
