# frozen_string_literal: true

require "rails_helper"

RSpec.describe "ParameterFilter" do
  describe "ログに残すパラメータ" do
    context "ログインする場合" do
      it "メールアドレスとパスワードが伏せられる" do
        login({auth: {email: active_user.email, password: "password"}})
        expect(request.filtered_parameters["auth"]).to eq("email" => "[FILTERED]", "password" => "[FILTERED]")
      end
    end
  end
end
