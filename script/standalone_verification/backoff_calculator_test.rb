# frozen_string_literal: true
#
# Standalone verification for Webhooks::BackoffCalculator. Stdlib only;
# actually executed in the build sandbox.

require_relative "../../app/services/webhooks/backoff_calculator"

failures = []

def check(failures, description)
  yield
  puts "PASS: #{description}"
rescue => e
  failures << "#{description} -- #{e.class}: #{e.message}"
  puts "FAIL: #{description} -- #{e.class}: #{e.message}"
end

# Deterministic RNG stub (always returns the range's minimum) so delay
# bounds can be asserted exactly instead of as a range.
class ZeroRng
  def rand(range)
    range.first
  end
end

calc = Webhooks::BackoffCalculator.new(base_seconds: 5, max_seconds: 3600, max_attempts: 8, rng: ZeroRng.new)

check(failures, "attempt 1 delay is base_seconds with zero jitter") do
  raise "got #{calc.delay_for(1)}" unless calc.delay_for(1) == 5
end

check(failures, "delay doubles each attempt (exponential)") do
  raise unless calc.delay_for(2) == 10
  raise unless calc.delay_for(3) == 20
  raise unless calc.delay_for(4) == 40
end

check(failures, "delay is capped at max_seconds") do
  raise "got #{calc.delay_for(20)}" unless calc.delay_for(20) == 3600
end

check(failures, "jitter adds 0-20% on top of the base/capped delay") do
  jittered = Webhooks::BackoffCalculator.new(
    base_seconds: 100, max_seconds: 10_000, rng: Random.new(42)
  )
  100.times do |n|
    delay = jittered.delay_for(1)
    raise "delay #{delay} below base" if delay < 100
    raise "delay #{delay} exceeds 20% jitter ceiling" if delay > 120
  end
end

check(failures, "attempt_number must be >= 1") do
  begin
    calc.delay_for(0)
    raise "expected ArgumentError, none raised"
  rescue ArgumentError
    # expected
  end
end

check(failures, "exhausted? is false below max_attempts and true at/after it") do
  raise if calc.exhausted?(7)
  raise unless calc.exhausted?(8)
  raise unless calc.exhausted?(9)
end

puts "\n#{failures.empty? ? "ALL PASSED" : "#{failures.size} FAILURE(S)"} (6 checks run)"
exit(failures.empty? ? 0 : 1)
