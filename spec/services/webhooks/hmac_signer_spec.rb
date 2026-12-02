require "rails_helper"

RSpec.describe Webhooks::HmacSigner do
  subject(:signer) { described_class.new("test_secret") }
  let(:body) { '{"hello":"world"}' }

  it "produces a verifiable signature" do
    signed = signer.sign(body)
    expect(signer.verify(body, signed[:header])).to eq(true)
  end

  it "rejects a tampered body" do
    signed = signer.sign(body)
    expect(signer.verify(body + "x", signed[:header])).to eq(false)
  end

  it "rejects a stale timestamp" do
    signed = signer.sign(body, timestamp: 10.minutes.ago.to_i)
    expect(signer.verify(body, signed[:header], tolerance: 300)).to eq(false)
  end
end
