# frozen_string_literal: true

require "rails_helper"

RSpec.describe Project do
  let(:user) { active_user }

  describe "バリデーション" do
    it "名前とユーザーがあれば保存できる" do
      expect(described_class.new(name: "test", user:)).to be_valid
    end

    it "名前は入力必須" do
      project = described_class.new(user:)
      expect(project).not_to be_valid
      expect(project.errors.full_messages).to eq(["プロジェクト名を入力してください"])
    end

    it "ユーザーは必須" do
      project = described_class.new(name: "test")
      expect(project).not_to be_valid
      expect(project.errors).to have_key(:user)
    end
  end

  context "ユーザーを削除する場合" do
    it "そのユーザーのプロジェクトだけが削除される" do
      count = user.projects.count
      expect(count).to be_positive
      expect { user.destroy! }.to change(described_class, :count).by(-count)
    end
  end

  describe "#response_json" do
    it "id、name、updatedAtだけを返す" do
      project = user.projects.create!(name: "test")
      expect(project.response_json).to eq(id: project.id, name: "test", updatedAt: project.updated_at)
    end
  end
end
