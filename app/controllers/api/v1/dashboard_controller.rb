module Api
  module V1
    class DashboardController < BaseController
      def show
        deliveries = Delivery.joins(:endpoint).where(endpoints: { user_id: current_user.id })
        counts = deliveries.group(:status).count

        render json: {
          endpoint_count: current_user.endpoints.active.count,
          event_count_last_30_days: current_user.events.where(created_at: 30.days.ago..).count,
          deliveries: {
            total: deliveries.count,
            succeeded: counts["succeeded"] || 0,
            failed: counts["failed"] || 0,
            pending: counts["pending"] || 0,
            processing: counts["processing"] || 0,
            abandoned: counts["abandoned"] || 0
          },
          success_rate_percent: success_rate(counts),
          recent_deliveries: deliveries.order(created_at: :desc).limit(10).map { |d| DeliverySerializer.new(d).as_json }
        }
      end

      private

      def success_rate(counts)
        total = counts.values.sum
        return 0.0 if total.zero?

        ((counts["succeeded"] || 0).to_f / total * 100).round(2)
      end
    end
  end
end
