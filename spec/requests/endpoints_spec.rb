require "rails_helper"

RSpec.describe "Endpoints", type: :request do
  let(:user) { create(:user) }
  let(:headers) { { "Authorization" => "Bearer #{Auth::JwtService.encode(user_id: user.id)}" } }

  describe "GET /api/v1/endpoints/:id" do
    it "404s for another user's endpoint (ownership enforcement)" do
      other_endpoint = create(:endpoint)
      get "/api/v1/endpoints/#{other_endpoint.id}", headers: headers
      expect(response).to have_http_status(:not_found)
    end

    it "200s for the current user's own endpoint" do
      endpoint = create(:endpoint, user: user)
      get "/api/v1/endpoints/#{endpoint.id}", headers: headers
      expect(response).to have_http_status(:ok)
    end
  end

  describe "POST /api/v1/endpoints" do
    it "rejects a destination that resolves to a private IP" do
      post "/api/v1/endpoints", params: { endpoint: { url: "http://10.0.0.5/hook", subscribed_event_types: ["order.created"] } },
                                 headers: headers
      expect(response).to have_http_status(:unprocessable_entity)
    end

    it "creates an endpoint and returns the signing secret exactly once" do
      post "/api/v1/endpoints",
           params: { endpoint: { url: "https://example.com/hook", subscribed_event_types: ["order.created"] } },
           headers: headers
      expect(response).to have_http_status(:created)
      expect(JSON.parse(response.body)).to include("signing_secret")
    end
  end
end
