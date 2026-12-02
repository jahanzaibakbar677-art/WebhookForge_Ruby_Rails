require "rails_helper"

RSpec.describe "Authentication", type: :request do
  describe "POST /api/v1/registration" do
    it "creates a user and returns a JWT" do
      post "/api/v1/registration", params: { registration: { email: "new@example.com", password: "StrongPassw0rd!" } }

      expect(response).to have_http_status(:created)
      expect(JSON.parse(response.body)).to include("token")
    end
  end

  describe "POST /api/v1/session" do
    it "returns a JWT for valid credentials" do
      user = create(:user, password: "StrongPassw0rd!")
      post "/api/v1/session", params: { session: { email: user.email, password: "StrongPassw0rd!" } }

      expect(response).to have_http_status(:ok)
    end

    it "rejects invalid credentials" do
      create(:user, email: "a@example.com", password: "StrongPassw0rd!")
      post "/api/v1/session", params: { session: { email: "a@example.com", password: "wrong" } }

      expect(response).to have_http_status(:unauthorized)
    end
  end

  describe "accessing a protected endpoint" do
    it "401s with no Authorization header" do
      get "/api/v1/endpoints"
      expect(response).to have_http_status(:unauthorized)
    end

    it "401s with an expired JWT" do
      user = create(:user)
      travel_to 2.hours.ago do
        @token = Auth::JwtService.encode(user_id: user.id)
      end

      get "/api/v1/endpoints", headers: { "Authorization" => "Bearer #{@token}" }
      expect(response).to have_http_status(:unauthorized)
    end

    it "200s with a valid API key" do
      key = create(:api_key)
      get "/api/v1/endpoints", headers: { "Authorization" => "Bearer #{key.plaintext_token}" }
      expect(response).to have_http_status(:ok)
    end

    it "401s with a revoked API key" do
      key = create(:api_key)
      key.revoke!
      get "/api/v1/endpoints", headers: { "Authorization" => "Bearer #{key.plaintext_token}" }
      expect(response).to have_http_status(:unauthorized)
    end
  end
end
