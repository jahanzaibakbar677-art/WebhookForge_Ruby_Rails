module Api
  module V1
    class DeliveriesController < BaseController
      def index
        deliveries = scoped_deliveries.recent_first
        pagy, page = pagy(deliveries, items: params[:per_page])
        render json: { deliveries: page.map { |d| DeliverySerializer.new(d).as_json }, pagination: pagy_metadata(pagy) }
      end

      def show
        delivery = scoped_deliveries.find(params[:id])
        render json: DeliverySerializer.new(delivery).as_json
      end

      # Manual retry: only allowed for deliveries that have reached a
      # terminal failure state (failed from exhausting automatic retries,
      # or abandoned). Resets the attempt counter's exhaustion by re-running
      # the same backoff-aware job path, starting a fresh attempt count.
      def retry
        delivery = scoped_deliveries.find(params[:id])

        unless %w[failed abandoned].include?(delivery.status)
          return render json: { error: "only failed or abandoned deliveries can be retried" }, status: :unprocessable_entity
        end

        delivery.update!(status: :pending)
        DeliveryJob.perform_later(delivery.id)

        render json: DeliverySerializer.new(delivery).as_json
      end

      private

      def scoped_deliveries
        if params[:endpoint_id]
          current_user.endpoints.find(params[:endpoint_id]).deliveries
        else
          Delivery.joins(:endpoint).where(endpoints: { user_id: current_user.id })
        end
      end
    end
  end
end
