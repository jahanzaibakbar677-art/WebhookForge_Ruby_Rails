require "rails_helper"

RSpec.describe User, type: :model do
  it { is_expected.to have_secure_password }
  it { is_expected.to have_many(:api_keys).dependent(:destroy) }
  it { is_expected.to have_many(:endpoints).dependent(:destroy) }
  it { is_expected.to validate_uniqueness_of(:email).case_insensitive }

  it "downcases email before save" do
    user = create(:user, email: "Mixed.Case@Example.com")
    expect(user.reload.email).to eq("mixed.case@example.com")
  end

  it "rejects a password without an uppercase letter, lowercase letter, and digit" do
    user = build(:user, password: "alllowercase")
    expect(user).not_to be_valid
    expect(user.errors[:password]).to be_present
  end

  it "defaults role to member" do
    expect(create(:user).role).to eq("member")
  end
end
