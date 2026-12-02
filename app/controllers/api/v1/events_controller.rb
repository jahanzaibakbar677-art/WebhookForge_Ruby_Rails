module Api
  module V1
    class EventsController < BaseController
      def index
        pagy, events = pagy(current_user.events.order(created_at: :desc), items: params[:per_page])
        render json: { events: events.map { |e| EventSerializer.new(e).as_json }, pagination: pagy_metadata(pagy) }
      end

      def show
        event = current_user.events.find(params[:id])
        render json: EventSerializer.new(event).as_json
      end

      def create
        event = current_user.events.new(event_params)

        if event.save
          render json: EventSerializer.new(event).as_json, status: :created
        else
          render json: { error: event.errors.full_messages.to_sentence }, status: :unprocessable_entity
        end
      end

      private

      def event_params
        params.require(:event).permit(:event_type, payload: {})
      end
    end
  end
end
