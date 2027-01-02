# frozen_string_literal: true

module Api
  module V1
    # プロジェクト一覧を表示するコントローラ
    class ProjectsController < ApplicationController
      before_action :authenticate_active_user

      def index
        render json: current_user.projects.order(:id).map(&:response_json)
      end
    end
  end
end
