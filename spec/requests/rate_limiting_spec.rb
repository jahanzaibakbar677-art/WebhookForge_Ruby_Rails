require "rails_helper"

RSpec.describe "Rate limiting", type: :request do
  it "throttles repeated login attempts from the same IP past the configured limit" do
    11.times do
      post "/api/v1/session", params: { session: { email: "x@example.com", password: "wrong" } },
                               headers: { "REMOTE_ADDR" => "203.0.113.9" }
    end

    expect(response).to have_http_status(:too_many_requests)
  end
end
