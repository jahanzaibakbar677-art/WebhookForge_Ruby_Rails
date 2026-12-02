require "rails_helper"

RSpec.describe Delivery, type: :model do
  it { is_expected.to belong_to(:event) }
  it { is_expected.to belong_to(:endpoint) }
  it { is_expected.to define_enum_for(:status).with_values(pending: 0, processing: 1, succeeded: 2, failed: 3, abandoned: 4) }

  it "enforces at most one delivery per (event, endpoint) pair at the database level" do
    delivery = create(:delivery)

    duplicate = Delivery.new(event: delivery.event, endpoint: delivery.endpoint)
    expect { duplicate.save!(validate: false) }.to raise_error(ActiveRecord::RecordNotUnique)
  end

  it "#terminal? is true for succeeded and abandoned, false otherwise" do
    expect(build(:delivery, status: :succeeded)).to be_terminal
    expect(build(:delivery, status: :abandoned)).to be_terminal
    expect(build(:delivery, status: :pending)).not_to be_terminal
    expect(build(:delivery, status: :failed)).not_to be_terminal
  end
end
