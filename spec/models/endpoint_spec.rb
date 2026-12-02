require "rails_helper"

RSpec.describe Endpoint, type: :model do
  it { is_expected.to belong_to(:user) }
  it { is_expected.to have_many(:deliveries).dependent(:destroy) }

  it "generates a unique signing secret on create" do
    endpoint = create(:endpoint)
    expect(endpoint.signing_secret).to match(/\Awhsec_[0-9a-f]{64}\z/)
  end

  it "rejects a URL that points at a private IP (SSRF guard)" do
    endpoint = build(:endpoint, url: "http://127.0.0.1/hook", user: create(:user))
    expect(endpoint).not_to be_valid
    expect(endpoint.errors[:url].join).to match(/not an allowed destination/)
  end

  it "rejects an unsupported subscribed event type" do
    endpoint = build(:endpoint, subscribed_event_types: ["totally.unknown"])
    expect(endpoint).not_to be_valid
  end

  it "#subscribes_to? is false when inactive even if the type matches" do
    endpoint = create(:endpoint, subscribed_event_types: ["order.created"], active: false)
    expect(endpoint.subscribes_to?("order.created")).to eq(false)
  end

  it "ownership: a user cannot load another user's endpoint through their own association" do
    owner = create(:user)
    other = create(:user)
    endpoint = create(:endpoint, user: owner)

    expect(other.endpoints.find_by(id: endpoint.id)).to be_nil
  end
end
