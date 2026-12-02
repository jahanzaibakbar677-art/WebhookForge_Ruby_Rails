module Api
  module V1
    class RegistrationsController < ApplicationController
      def create
        user = User.new(registration_params)

        if user.save
          render json: { user: UserSerializer.new(user).as_json, token: Auth::JwtService.encode(user_id: user.id) },
                 status: :created
        else
          render json: { error: user.errors.full_messages.to_sentence }, status: :unprocessable_entity
        end
      end

      private

      def registration_params
        params.require(:registration).permit(:email, :password)
      end
    end
  end
end
