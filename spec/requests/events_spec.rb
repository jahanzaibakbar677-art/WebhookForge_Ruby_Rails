require "rails_helper"

RSpec.describe "Events", type: :request do
  let(:user) { create(:user) }
  let(:headers) { { "Authorization" => "Bearer #{Auth::JwtService.encode(user_id: user.id)}" } }

  describe "POST /api/v1/events" do
    it "publishes an event and fans out to subscribed endpoints" do
      create(:endpoint, user: user, subscribed_event_types: ["order.created"])

      expect {
        post "/api/v1/events", params: { event: { event_type: "order.created", payload: { order_id: 1 } } }, headers: headers
      }.to have_enqueued_job(DeliveryJob)

      expect(response).to have_http_status(:created)
    end

    it "422s for an unsupported event_type" do
      post "/api/v1/events", params: { event: { event_type: "bogus", payload: {} } }, headers: headers
      expect(response).to have_http_status(:unprocessable_entity)
    end
  end
end
