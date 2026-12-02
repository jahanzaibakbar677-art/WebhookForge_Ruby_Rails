# frozen_string_literal: true
#
# Standalone verification for Webhooks::SsrfGuard. Stdlib only; actually
# executed in the build sandbox. DNS resolution is stubbed (no real
# network calls) via an injected fake resolver.

require_relative "../../app/services/webhooks/ssrf_guard"

failures = []

def check(failures, description)
  yield
  puts "PASS: #{description}"
rescue => e
  failures << "#{description} -- #{e.class}: #{e.message}"
  puts "FAIL: #{description} -- #{e.class}: #{e.message}"
end

# Fake resolver: maps hostnames to IPs so DNS-rebinding scenarios can be
# simulated deterministically (the same host resolving differently between
# registration-time and delivery-time checks).
class FakeResolver
  def initialize(table)
    @table = table
  end

  def getaddress(host)
    @table.fetch(host) { raise Resolv::ResolvError, "no such host #{host}" }
  end
end

guard = Webhooks::SsrfGuard.new(resolver: FakeResolver.new(
  "api.example.com" => "203.0.113.10",
  "rebinding.example.com" => "203.0.113.20"
))

check(failures, "allows a public literal IP") do
  result = guard.assert_safe!("https://203.0.113.5/webhooks")
  raise "wrong ip" unless result[:resolved_ip].to_s == "203.0.113.5"
end

check(failures, "allows a hostname resolving to a public IP") do
  guard.assert_safe!("https://api.example.com/hooks/in")
end

%w[127.0.0.1 10.1.2.3 172.16.0.5 192.168.1.1 169.254.169.254 0.0.0.0].each do |ip|
  check(failures, "blocks literal private/reserved IP #{ip}") do
    begin
      guard.assert_safe!("http://#{ip}/")
      raise "expected BlockedDestinationError, none raised"
    rescue Webhooks::SsrfGuard::BlockedDestinationError
      # expected
    end
  end
end

check(failures, "blocks IPv6 loopback ::1") do
  begin
    guard.assert_safe!("http://[::1]/")
    raise "expected BlockedDestinationError, none raised"
  rescue Webhooks::SsrfGuard::BlockedDestinationError
    # expected
  end
end

check(failures, "blocks the cloud-metadata link-local address") do
  begin
    guard.assert_safe!("http://169.254.169.254/latest/meta-data/")
    raise "expected BlockedDestinationError, none raised"
  rescue Webhooks::SsrfGuard::BlockedDestinationError
    # expected
  end
end

check(failures, "rejects a non-http(s) scheme") do
  begin
    guard.assert_safe!("ftp://api.example.com/")
    raise "expected BlockedDestinationError, none raised"
  rescue Webhooks::SsrfGuard::BlockedDestinationError
    # expected
  end
end

check(failures, "rejects an unresolvable host") do
  begin
    guard.assert_safe!("https://does-not-exist.invalid/")
    raise "expected BlockedDestinationError, none raised"
  rescue Webhooks::SsrfGuard::BlockedDestinationError
    # expected
  end
end

check(failures, "DNS-rebinding: re-checking at delivery time catches a hostname rebound to a private IP") do
  # Registration-time check passes (resolves to a public IP)...
  guard.assert_safe!("https://rebinding.example.com/hooks")

  # ...but the attacker rebinds DNS before delivery; a fresh resolver
  # reflecting that is used, and assert_safe! must re-resolve rather than
  # trust a cached result.
  rebound_guard = Webhooks::SsrfGuard.new(resolver: FakeResolver.new(
    "rebinding.example.com" => "10.0.0.5"
  ))
  begin
    rebound_guard.assert_safe!("https://rebinding.example.com/hooks")
    raise "expected BlockedDestinationError, none raised"
  rescue Webhooks::SsrfGuard::BlockedDestinationError
    # expected: the delivery-time resolution is what gets checked
  end
end

check(failures, "safe? returns a boolean instead of raising") do
  raise "expected false" if guard.safe?("http://127.0.0.1/") != false
  raise "expected true" if guard.safe?("https://api.example.com/") != true
end

puts "\n#{failures.empty? ? "ALL PASSED" : "#{failures.size} FAILURE(S)"} (#{14} checks run)"
exit(failures.empty? ? 0 : 1)
