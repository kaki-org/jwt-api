# frozen_string_literal: true

# Be sure to restart your server when you modify this file.

# Avoid CORS issues when API is called from the frontend app.
# Handle Cross-Origin Resource Sharing (CORS) in order to accept cross-origin AJAX requests.

# Read more: https://github.com/cyu/rack-cors

# スキームの無い値を渡すとrack-corsは全スキームを許可するため、必ずスキーム付きのoriginにする
api_domain = ENV["API_DOMAIN"].presence || "localhost:3000"
cors_origin = if api_domain.include?("://")
  api_domain
else
  "#{Rails.env.production? ? "https" : "http"}://#{api_domain}"
end

Rails.application.config.middleware.insert_before 0, Rack::Cors do
  allow do
    origins cors_origin

    resource "*",
      headers: :any,
      methods: %i[get post put patch delete options head],
      credentials: true
    # Nuxtからは `XMLHttpRequest.withCredentials: true`が送信される
    # credentials: trueを設定する事で `Access-Control-Allow-Credentials: true` をセットしてNuxtへ返す
  end
end
