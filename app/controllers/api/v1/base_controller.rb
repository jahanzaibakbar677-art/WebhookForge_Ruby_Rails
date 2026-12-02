module Api
  module V1
    # All authenticated endpoints inherit from this controller. Two
    # independent credential types are accepted:
    #
    #   * `Authorization: Bearer <jwt>`      — issued at /api/v1/session (login)
    #   * `Authorization: Bearer wf_live_...` — a long-lived ApiKey token,
    #                                           intended for server-to-server use
    #
    # current_user is set either way, so controllers don't need to know
    # which credential type was used.
    class BaseController < ApplicationController
      include Pagy::Backend

      before_action :authenticate!

      attr_reader :current_user, :current_api_key

      private

      def authenticate!
        token = bearer_token
        return render_unauthorized if token.blank?

        if token.start_with?(ApiKey::TOKEN_PREFIX)
          authenticate_with_api_key!(token)
        else
          authenticate_with_jwt!(token)
        end
      end

      def bearer_token
        header = request.headers["Authorization"]
        return nil if header.blank?

        header.split(" ", 2).last
      end

      def authenticate_with_api_key!(token)
        @current_api_key = ApiKey.active.find_by_token(token)
        return render_unauthorized if @current_api_key.nil?

        @current_api_key.touch(:last_used_at)
        @current_user = @current_api_key.user
      end

      def authenticate_with_jwt!(token)
        payload = Auth::JwtService.decode(token)
        @current_user = User.find(payload[:sub])
      rescue Auth::JwtService::TokenError, ActiveRecord::RecordNotFound
        render_unauthorized
      end

      def render_unauthorized
        render json: { error: "unauthorized" }, status: :unauthorized
      end

      def require_admin!
        render json: { error: "forbidden" }, status: :forbidden unless current_user&.admin?
      end
    end
  end
end
