# frozen_string_literal: true

# 共通のコントローラ
class ApplicationController < ActionController::API
  # 301リダイレクト(本番環境のみ有効)
  before_action :moved_permanently, if: :redirect?
  # Cookieを扱う
  include ActionController::Cookies
  # 認可を行う
  include UserAuthenticateService

  # CSRF対策
  before_action :xhr_request?

  private

  # XMLHttpRequestでない場合は403エラーを返す
  def xhr_request?
    # リクエストヘッダ X-Requested-With: 'XMLHttpRequest' の存在を判定
    return false if request.xhr?

    render status: :forbidden, json: {status: 403, error: "Forbidden"}
  end

  # Internal Server Error
  def response_500(msg = "Internal Server Error")
    render status: 500, json: {status: 500, error: msg}
  end

  # リダイレクト条件に一致した場合はtrueを返す
  # BASE_URL自体がherokuapp.comの場合は、同じURLへの転送を繰り返すため対象外にする
  def redirect?
    redirect_domain = "herokuapp.com"
    base_url = ENV["BASE_URL"]
    Rails.env.production? && base_url.present? && request.host.include?(redirect_domain) &&
      URI.parse(base_url).host != request.host
  end

  # 301リダイレクトを行う(転送先は環境変数で固定のため、別ホストへの転送を許可する)
  def moved_permanently
    redirect_to "#{ENV["BASE_URL"]}#{request.path}", status: 301, allow_other_host: true
  end
end
