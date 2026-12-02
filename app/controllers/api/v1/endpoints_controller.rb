module Api
  module V1
    class EndpointsController < BaseController
      before_action :set_endpoint, only: %i[show update destroy]

      def index
        render json: current_user.endpoints.order(created_at: :desc).map { |e| EndpointSerializer.new(e).as_json }
      end

      def show
        render json: EndpointSerializer.new(@endpoint).as_json
      end

      def create
        endpoint = current_user.endpoints.new(endpoint_params)

        if endpoint.save
          render json: EndpointSerializer.new(endpoint).as_json.merge(signing_secret: endpoint.signing_secret),
                 status: :created
        else
          render json: { error: endpoint.errors.full_messages.to_sentence }, status: :unprocessable_entity
        end
      end

      def update
        if @endpoint.update(endpoint_update_params)
          render json: EndpointSerializer.new(@endpoint).as_json
        else
          render json: { error: @endpoint.errors.full_messages.to_sentence }, status: :unprocessable_entity
        end
      end

      def destroy
        @endpoint.update!(active: false)
        head :no_content
      end

      private

      def set_endpoint
        @endpoint = current_user.endpoints.find(params[:id])
      end

      def endpoint_params
        params.require(:endpoint).permit(:url, subscribed_event_types: [])
      end

      def endpoint_update_params
        params.require(:endpoint).permit(:url, :active, subscribed_event_types: [])
      end
    end
  end
end
