# frozen_string_literal: true
#
# Standalone verification for Webhooks::HmacSigner. Does NOT require Rails,
# RSpec, or any gem outside the Ruby standard library, so it was actually
# executed in the build sandbox (see PROJECT_REPORT.md) even though the
# full Rails app could not be booted there.

require_relative "../../app/services/webhooks/hmac_signer"

failures = []

def check(failures, description)
  yield
  puts "PASS: #{description}"
rescue => e
  failures << "#{description} -- #{e.class}: #{e.message}"
  puts "FAIL: #{description} -- #{e.class}: #{e.message}"
end

secret = "whsec_test_secret_123"
signer = Webhooks::HmacSigner.new(secret)
body = '{"event":"endpoint.created","id":"evt_1"}'

check(failures, "sign returns a 64-char hex digest") do
  result = signer.sign(body, timestamp: 1_700_000_000)
  raise "wrong length" unless result[:signature].length == 64
  raise "not hex" unless result[:signature] =~ /\A[0-9a-f]+\z/
end

check(failures, "sign is deterministic for the same timestamp") do
  a = signer.sign(body, timestamp: 1_700_000_000)
  b = signer.sign(body, timestamp: 1_700_000_000)
  raise "mismatch" unless a[:signature] == b[:signature]
end

check(failures, "verify! accepts a freshly signed header") do
  signed = signer.sign(body, timestamp: Time.now.to_i)
  signer.verify!(body, signed[:header])
end

check(failures, "verify! rejects a tampered body") do
  signed = signer.sign(body, timestamp: Time.now.to_i)
  begin
    signer.verify!(body + "tampered", signed[:header])
    raise "expected InvalidSignatureError, none raised"
  rescue Webhooks::HmacSigner::InvalidSignatureError
    # expected
  end
end

check(failures, "verify! rejects a stale timestamp outside tolerance") do
  signed = signer.sign(body, timestamp: Time.now.to_i - 10_000)
  begin
    signer.verify!(body, signed[:header], tolerance: 300)
    raise "expected InvalidSignatureError, none raised"
  rescue Webhooks::HmacSigner::InvalidSignatureError => e
    raise "wrong reason: #{e.message}" unless e.message.include?("tolerance")
  end
end

check(failures, "verify! rejects a malformed header") do
  begin
    signer.verify!(body, "not-a-real-header")
    raise "expected InvalidSignatureError, none raised"
  rescue Webhooks::HmacSigner::InvalidSignatureError => e
    raise "wrong reason: #{e.message}" unless e.message.include?("malformed")
  end
end

check(failures, "verify (non-bang) returns false instead of raising") do
  raise "expected false" if signer.verify(body, "garbage") != false
end

check(failures, "different secrets produce different signatures") do
  other = Webhooks::HmacSigner.new("a-completely-different-secret")
  a = signer.sign(body, timestamp: 1_700_000_000)[:signature]
  b = other.sign(body, timestamp: 1_700_000_000)[:signature]
  raise "signatures matched across secrets" if a == b
end

check(failures, "blank secret is rejected at construction") do
  begin
    Webhooks::HmacSigner.new("")
    raise "expected ArgumentError, none raised"
  rescue ArgumentError
    # expected
  end
end

puts "\n#{failures.empty? ? "ALL PASSED" : "#{failures.size} FAILURE(S)"} (9 checks run)"
exit(failures.empty? ? 0 : 1)
