# frozen_string_literal: true

module Api
  module V1
    # Token認証を行う為のコントローラ
    class AuthTokenController < ApplicationController
      include UserSessionizeService

      # 404エラーが発生した場合にヘッダーのみを返す
      rescue_from UserAuth.not_found_exception_class, with: :not_found
      # refresh_tokenのInvalidJitErrorが発生した場合はカスタムエラーを返す
      rescue_from JWT::InvalidJtiError, with: :invalid_jti

      # 同一IPからのログイン試行回数を制限する(回数はRails.cacheで数える)
      rate_limit to: UserAuth.login_rate_limit, within: UserAuth.login_rate_limit_period,
        with: :too_many_requests, only: [:create]
      # userのログイン情報を確認する
      before_action :authenticate, only: [:create]
      # 処理前にsessionを削除する
      before_action :delete_session, only: [:create]
      # session_userを取得、存在しない場合は401を返す
      before_action :sessionize_user, only: [:destroy]
      # 新しいトークンを発行するrefreshは、アクティブなユーザーに限る
      before_action :sessionize_active_user, only: [:refresh]

      # ログイン
      def create
        @user = login_user
        token_service = AuthTokenService.new(@user)
        response_builder = AuthResponseBuilder.new(@user, token_service)

        refresh_token_to_cookie(token_service)
        log_login("succeeded", user_id: @user.id)
        render json: response_builder.build_login_response
      end

      # リフレッシュ
      def refresh
        @user = session_user
        token_service = AuthTokenService.new(@user)
        response_builder = AuthResponseBuilder.new(@user, token_service)

        refresh_token_to_cookie(token_service)
        render json: response_builder.build_login_response
      end

      # ログアウト
      def destroy
        delete_session if session_user.forget
        if cookies[session_key].nil?
          head(:ok)
        else
          response_500("Could not delete session")
        end
      end

      private

      # emailとpasswordが一致するアクティブなユーザーを返す
      # authenticate_byはユーザーが居ない場合もパスワードをハッシュ化し、応答時間から登録の有無を推測されるのを防ぐ
      def login_user
        @_login_user ||= begin
          email, password = auth_params.values_at(:email, :password).map(&:to_s)
          # NUL文字はbcryptとPostgreSQLが例外にするため、一致しない資格情報として扱う
          unless [email, password].any? { |value| value.include?("\0") }
            User.authenticate_by(email:, activated: true, password:)
          end
        end
      end

      # ログインユーザーが居ない、もしくはpasswordが一致しない場合404を返す
      def authenticate
        return if login_user.present?

        log_login("failed")
        raise UserAuth.not_found_exception_class
      end

      # ログイン試行の監査ログ。メールアドレスは残さない
      def log_login(result, details = {})
        Rails.logger.info({event: "login_#{result}", ip: request.remote_ip, **details}.to_json)
      end

      # ログイン試行回数の上限を超えた場合の処理
      def too_many_requests
        log_login("rate_limited")
        response.headers["Retry-After"] = UserAuth.login_rate_limit_period.to_i.to_s
        response_builder = AuthResponseBuilder.new(nil)
        render status: :too_many_requests, json: response_builder.build_error_response(429, "Too many login attempts")
      end

      # refresh_tokenをcookieにセットする
      def refresh_token_to_cookie(token_service)
        cookies[session_key] = token_service.refresh_token_cookie_options
      end

      # 404ヘッダーのみの返却を行う
      # Doc: https://gist.github.com/mlanett/a31c340b132ddefa9cca
      def not_found
        head(:not_found)
      end

      # decode jti != user.refresh_jti のエラー処理
      def invalid_jti
        response_builder = AuthResponseBuilder.new(nil)
        render status: 401, json: response_builder.build_invalid_jti_response
      end

      def auth_params
        params.expect(auth: [:email, :password])
      end
    end
  end
end
