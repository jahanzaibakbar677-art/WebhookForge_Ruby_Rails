require "rails_helper"

RSpec.describe Webhooks::BackoffCalculator do
  subject(:calc) { described_class.new(base_seconds: 5, max_seconds: 60, max_attempts: 4) }

  it "grows exponentially and respects the cap" do
    expect(calc.delay_for(1)).to be_between(5, 6)
    expect(calc.delay_for(5)).to be <= 60 * 1.2
  end

  it "is exhausted at max_attempts" do
    expect(calc.exhausted?(4)).to eq(true)
    expect(calc.exhausted?(3)).to eq(false)
  end
end
