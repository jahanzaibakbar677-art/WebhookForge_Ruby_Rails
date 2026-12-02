require "rails_helper"

RSpec.describe "Deliveries", type: :request do
  let(:user) { create(:user) }
  let(:headers) { { "Authorization" => "Bearer #{Auth::JwtService.encode(user_id: user.id)}" } }

  describe "POST /api/v1/deliveries/:id/retry" do
    it "re-enqueues a failed delivery" do
      endpoint = create(:endpoint, user: user)
      event = create(:event, user: user)
      delivery = create(:delivery, event: event, endpoint: endpoint, status: :failed, attempt_count: 8)

      expect {
        post "/api/v1/deliveries/#{delivery.id}/retry", headers: headers
      }.to have_enqueued_job(DeliveryJob).with(delivery.id)

      expect(response).to have_http_status(:ok)
      expect(delivery.reload.status).to eq("pending")
    end

    it "422s for a delivery that is still pending (not yet terminal)" do
      endpoint = create(:endpoint, user: user)
      event = create(:event, user: user)
      delivery = create(:delivery, event: event, endpoint: endpoint, status: :pending)

      post "/api/v1/deliveries/#{delivery.id}/retry", headers: headers
      expect(response).to have_http_status(:unprocessable_entity)
    end

    it "404s for a delivery belonging to another user's endpoint" do
      other_delivery = create(:delivery, status: :failed)
      post "/api/v1/deliveries/#{other_delivery.id}/retry", headers: headers
      expect(response).to have_http_status(:not_found)
    end
  end
end
