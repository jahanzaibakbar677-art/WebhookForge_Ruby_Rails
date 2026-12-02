module Api
  module V1
    class SessionsController < ApplicationController
      def create
        user = User.find_by(email: session_params[:email]&.downcase)

        if user&.authenticate(session_params[:password])
          render json: { user: UserSerializer.new(user).as_json, token: Auth::JwtService.encode(user_id: user.id) }
        else
          render json: { error: "invalid email or password" }, status: :unauthorized
        end
      end

      private

      def session_params
        params.require(:session).permit(:email, :password)
      end
    end
  end
end
