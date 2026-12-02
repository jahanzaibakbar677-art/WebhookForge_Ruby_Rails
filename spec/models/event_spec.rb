require "rails_helper"

RSpec.describe Event, type: :model do
  it { is_expected.to belong_to(:user) }
  it { is_expected.to validate_presence_of(:payload) }

  it "rejects an event_type outside Endpoint::SUPPORTED_EVENT_TYPES" do
    event = build(:event, event_type: "not.a.real.type")
    expect(event).not_to be_valid
  end

  it "fans out a Delivery + DeliveryJob to every active, subscribed endpoint owned by the same user" do
    user = create(:user)
    matching = create(:endpoint, user: user, subscribed_event_types: ["order.created"])
    create(:endpoint, user: user, subscribed_event_types: ["payment.succeeded"]) # non-matching type
    create(:endpoint, user: user, subscribed_event_types: ["order.created"], active: false) # inactive
    other_users_endpoint = create(:endpoint, subscribed_event_types: ["order.created"]) # different user

    expect {
      create(:event, user: user, event_type: "order.created")
    }.to have_enqueued_job(DeliveryJob).exactly(1).times

    delivery = Delivery.last
    expect(delivery.endpoint).to eq(matching)
    expect(Delivery.where(endpoint: other_users_endpoint)).to be_empty
  end
end
