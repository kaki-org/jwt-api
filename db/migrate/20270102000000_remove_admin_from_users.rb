# frozen_string_literal: true

# 参照されていないadminカラムをユーザテーブルから削除する
class RemoveAdminFromUsers < ActiveRecord::Migration[8.1]
  def change
    remove_column :users, :admin, :boolean, null: false, default: false
  end
end
