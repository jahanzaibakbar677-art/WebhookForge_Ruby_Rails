require "rails_helper"

RSpec.describe Webhooks::DeliveryAttempt do
  let(:endpoint) { create(:endpoint, url: "https://example.com/hook") }
  let(:event) { create(:event, user: endpoint.user) }
  let(:delivery) { create(:delivery, event: event, endpoint: endpoint) }

  it "marks the delivery succeeded on a 2xx response" do
    stub_request(:post, "https://example.com/hook").to_return(status: 200, body: "ok")

    expect(described_class.new(delivery).call).to eq(true)
    expect(delivery.reload.status).to eq("succeeded")
    expect(delivery.response_code).to eq(200)
  end

  it "marks the delivery failed on a non-2xx response" do
    stub_request(:post, "https://example.com/hook").to_return(status: 500, body: "boom")

    expect(described_class.new(delivery).call).to eq(false)
    expect(delivery.reload.status).to eq("failed")
  end

  it "signs the outgoing request with the endpoint's signing secret" do
    stub_request(:post, "https://example.com/hook")
      .with { |req| req.headers["X-Webhookforge-Signature"].present? }
      .to_return(status: 200)

    described_class.new(delivery).call
  end

  it "refuses to deliver to a destination that is unsafe at delivery time" do
    endpoint.update_column(:url, "https://rebind-after-registration.example.com/hook")
    rebinding_resolver = Object.new
    def rebinding_resolver.getaddress(_host) = "127.0.0.1"

    attempt = described_class.new(delivery, ssrf_guard: Webhooks::SsrfGuard.new(resolver: rebinding_resolver))
    expect { attempt.call }.to raise_error(Webhooks::SsrfGuard::BlockedDestinationError)
  end
end
