# frozen_string_literal: true

# 起動時に環境変数から決める設定値
# initializerから使うため、autoloadの対象にせずrequireで読み込む
module BootSettings
  module_function

  # CORSで許可するorigin
  # スキームの無い値を渡すとrack-corsは全スキームを許可するため、必ずスキーム付きにする
  # 空文字は「許可するoriginなし」とみなし、未設定時の既定値を使わない
  def cors_origin(api_domain, production: Rails.env.production?)
    api_domain ||= "localhost:3000"
    return api_domain if api_domain.empty? || api_domain.include?("://")

    "#{production ? "https" : "http"}://#{api_domain}"
  end

  # JWTのiss/audに使うURL
  # 無いとiss/aud検証が無効になるため、productionでは起動させない
  def jwt_base_url(base_url, production: Rails.env.production?)
    if production && base_url.blank?
      raise "BASE_URL is required in production (used for JWT iss/aud verification)"
    end

    base_url
  end
end
