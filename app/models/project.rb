# frozen_string_literal: true

# Projectモデル
class Project < ApplicationRecord
  belongs_to :user

  validates :name, presence: true

  # 共通のJSONレスポンス(キーはフロントに合わせてcamelCase)
  def response_json
    {id:, name:, updatedAt: updated_at}
  end
end
