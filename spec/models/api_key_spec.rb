require "rails_helper"

RSpec.describe ApiKey, type: :model do
  it "exposes the plaintext token only once, at creation" do
    key = create(:api_key)
    expect(key.plaintext_token).to match(/\Awf_live_[0-9a-f]{48}\z/)

    reloaded = ApiKey.find(key.id)
    expect(reloaded.plaintext_token).to be_nil
    expect(reloaded.attributes).not_to include("plaintext_token")
  end

  it "never stores the raw token, only its digest" do
    key = create(:api_key)
    expect(key.token_digest).to eq(Digest::SHA256.hexdigest(key.plaintext_token))
    expect(ApiKey.column_names).not_to include("token")
  end

  it ".find_by_token finds an active key by its raw token and ignores revoked ones" do
    key = create(:api_key)
    expect(ApiKey.find_by_token(key.plaintext_token)).to eq(key)

    key.revoke!
    expect(ApiKey.find_by_token(key.plaintext_token)).to be_nil
  end
end
