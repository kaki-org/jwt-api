# frozen_string_literal: true

require "rails_helper"

RSpec.describe "Api::V1::Projects" do
  let(:user) { User.create!(name: "test", email: "projects@example.com", password: "password", activated: true) }
  let(:token) { user.encode_access_token.token }

  describe "GET /api/v1/projects" do
    context "プロジェクトがある場合" do
      let(:updated_at) { Time.utc(2026, 1, 2, 3, 4, 5) }
      let!(:first_project) { user.projects.create!(name: "first", updated_at:) }
      let!(:second_project) { user.projects.create!(name: "second", updated_at: updated_at - 1.day) }

      it "自分のプロジェクトだけをid順に返す" do
        # seedで他のユーザーのプロジェクトも登録されている
        expect(Project.where.not(user:)).to exist

        projects_api(token)
        expect(response).to have_http_status(:ok)
        expect(res_body.pluck("id")).to eq([first_project.id, second_project.id])
      end

      it "id、name、updatedAtを返す" do
        projects_api(token)
        project = res_body.first
        expect(project.keys).to contain_exactly("id", "name", "updatedAt")
        expect(project["name"]).to eq("first")
        expect(Time.iso8601(project["updatedAt"])).to eq(updated_at)
      end
    end

    context "プロジェクトがない場合" do
      it "空の配列を返す" do
        projects_api(token)
        expect(response).to have_http_status(:ok)
        expect(res_body).to eq([])
      end
    end

    context "アクセストークンがない場合" do
      it "401が返り、bodyは空" do
        get api("/projects"), xhr: true
        expect(response).to have_http_status(:unauthorized)
        expect(response.body).not_to be_present
      end
    end

    context "アクティブユーザーでない場合" do
      before { user.update!(activated: false) }

      it "401が返り、bodyは空" do
        projects_api(token)
        expect(response).to have_http_status(:unauthorized)
        expect(response.body).not_to be_present
      end
    end

    context "Ajax通信でない場合" do
      it "403が返る" do
        get api("/projects"), headers: auth(token)
        expect(response).to have_http_status(:forbidden)
        expect(res_body["error"]).to eq("Forbidden")
      end
    end
  end
end
