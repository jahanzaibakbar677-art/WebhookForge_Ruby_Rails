module Api
  module V1
    class ApiKeysController < BaseController
      def index
        render json: current_user.api_keys.order(created_at: :desc).map { |k| ApiKeySerializer.new(k).as_json }
      end

      def create
        key = current_user.api_keys.create!(api_key_params)

        # plaintext_token is only ever available on the in-memory object
        # returned from #create, immediately after creation. It cannot be
        # retrieved again afterwards.
        render json: ApiKeySerializer.new(key).as_json.merge(token: key.plaintext_token), status: :created
      end

      def destroy
        key = current_user.api_keys.find(params[:id])
        key.revoke!
        head :no_content
      end

      private

      def api_key_params
        params.require(:api_key).permit(:name)
      end
    end
  end
end
