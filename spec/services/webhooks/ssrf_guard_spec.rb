require "rails_helper"

RSpec.describe Webhooks::SsrfGuard do
  subject(:guard) { described_class.new }

  it "allows a public address" do
    expect(guard.safe?("https://203.0.113.5/hook")).to eq(true)
  end

  %w[http://127.0.0.1/ http://10.1.1.1/ http://169.254.169.254/ http://192.168.1.1/].each do |url|
    it "blocks #{url}" do
      expect(guard.safe?(url)).to eq(false)
    end
  end

  it "blocks non-http(s) schemes" do
    expect(guard.safe?("ftp://example.com/")).to eq(false)
  end
end
