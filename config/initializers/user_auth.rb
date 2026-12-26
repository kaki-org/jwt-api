# frozen_string_literal: true

# BASE_URLが無いとJWTのiss/aud検証が無効になるため、productionでは起動させない
if Rails.env.production? && ENV["BASE_URL"].blank?
  raise "BASE_URL is required in production (used for JWT iss/aud verification)"
end

# ユーザ認証モジュール
module UserAuth
  # access tokenの有効期限
  mattr_accessor :access_token_lifetime
  self.access_token_lifetime = 30.minute
  # self.access_token_lifetime = 10.seconds # テスト用

  # refresh tokenの有効期限
  mattr_accessor :refresh_token_lifetime
  self.refresh_token_lifetime = 1.day

  # ログイン試行の上限(同一IPからの回数 / 期間)
  mattr_accessor :login_rate_limit
  self.login_rate_limit = 5
  mattr_accessor :login_rate_limit_period
  self.login_rate_limit_period = 1.minute

  # cookieからrefresh tokenを取得する際のキー
  mattr_accessor :session_key
  self.session_key = :refresh_token

  # userを識別するクレーム名
  mattr_accessor :user_claim
  self.user_claim = :sub

  # JWTの発行者を識別する文字列(認可サーバーURL)
  mattr_accessor :token_issuer
  self.token_issuer = ENV.fetch("BASE_URL", nil)

  # JWTの受信者を識別する文字列(保護リソースURL)
  mattr_accessor :token_audience
  self.token_audience = ENV.fetch("BASE_URL", nil)

  # JWTの署名アルゴリズム
  mattr_accessor :token_signature_algorithm
  self.token_signature_algorithm = "HS256"

  # 署名・検証に使用する秘密鍵
  # ENV["SECRET_KEY_BASE"] → credentials → 自動生成 の順で解決される。
  # RAILS_MASTER_KEY 不要の ENV 運用とするため secret_key_base を直接参照する。
  mattr_accessor :token_secret_signature_key
  self.token_secret_signature_key = Rails.application.secret_key_base

  # 署名・検証に使用する公開鍵(RS256)
  mattr_accessor :token_public_key
  self.token_public_key = nil

  # ユーザーが見つからない場合のエラーを指定
  mattr_accessor :not_found_exception_class
  self.not_found_exception_class = ActiveRecord::RecordNotFound
end
