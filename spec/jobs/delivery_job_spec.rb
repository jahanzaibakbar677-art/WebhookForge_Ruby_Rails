require "rails_helper"

RSpec.describe DeliveryJob, type: :job do
  let(:endpoint) { create(:endpoint) }
  let(:event) { create(:event, user: endpoint.user) }
  let(:delivery) { create(:delivery, event: event, endpoint: endpoint, status: :pending) }

  it "no-ops for a delivery that is already in a terminal state (duplicate-job protection)" do
    delivery.update!(status: :succeeded)
    expect(Webhooks::DeliveryAttempt).not_to receive(:new)

    described_class.perform_now(delivery.id)
  end

  it "no-ops silently if the delivery no longer exists" do
    expect { described_class.perform_now(SecureRandom.uuid) }.not_to raise_error
  end

  it "schedules a retry with backoff after a failed attempt, until attempts are exhausted" do
    stub_request(:post, endpoint.url).to_return(status: 500)

    expect {
      described_class.perform_now(delivery.id)
    }.to have_enqueued_job(DeliveryJob).with(delivery.id)

    expect(delivery.reload.status).to eq("failed")
  end

  it "marks the delivery abandoned once max_attempts is reached, instead of retrying forever" do
    delivery.update!(attempt_count: Webhooks::BackoffCalculator::DEFAULT_MAX_ATTEMPTS - 1)
    stub_request(:post, endpoint.url).to_return(status: 500)

    expect {
      described_class.perform_now(delivery.id)
    }.not_to have_enqueued_job(DeliveryJob)

    expect(delivery.reload.status).to eq("abandoned")
  end
end
