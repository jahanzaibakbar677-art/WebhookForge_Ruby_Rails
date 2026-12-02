# frozen_string_literal: true

require "resolv"
require "ipaddr"
require "uri"

module Webhooks
  # Blocks webhook endpoints from being registered or delivered to
  # localhost, private, link-local, or other reserved IP ranges — and
  # protects against DNS-rebinding, where a hostname resolves to a safe
  # IP at registration time but to a private IP at delivery time.
  #
  # Pure logic (URI/Resolv/IPAddr are stdlib), so it is unit tested in
  # isolation without a running Rails app or network access.
  class SsrfGuard
    class BlockedDestinationError < StandardError; end

    BLOCKED_RANGES = [
      IPAddr.new("0.0.0.0/8"),
      IPAddr.new("10.0.0.0/8"),
      IPAddr.new("100.64.0.0/10"),   # carrier-grade NAT
      IPAddr.new("127.0.0.0/8"),     # loopback
      IPAddr.new("169.254.0.0/16"),  # link-local / cloud metadata
      IPAddr.new("172.16.0.0/12"),
      IPAddr.new("192.0.0.0/24"),
      IPAddr.new("192.168.0.0/16"),
      IPAddr.new("198.18.0.0/15"),
      IPAddr.new("224.0.0.0/4"),     # multicast
      IPAddr.new("240.0.0.0/4"),     # reserved
      IPAddr.new("::1/128"),
      IPAddr.new("fc00::/7"),        # unique local
      IPAddr.new("fe80::/10")        # link-local
    ].freeze

    ALLOWED_SCHEMES = %w[http https].freeze

    # resolver is injectable so specs can stub DNS resolution without
    # making real network calls.
    def initialize(resolver: Resolv)
      @resolver = resolver
    end

    # Raises BlockedDestinationError if the URL is unsafe to register
    # or deliver to *right now* (resolves DNS fresh every call, so a
    # hostname that was safe at registration and has since been
    # rebound to a private IP is still caught at delivery time).
    def assert_safe!(url)
      uri = parse(url)
      ip = resolve!(uri.host)

      if blocked?(ip)
        raise BlockedDestinationError, "#{uri.host} resolves to blocked address #{ip}"
      end

      { uri: uri, resolved_ip: ip }
    end

    def safe?(url)
      assert_safe!(url)
      true
    rescue BlockedDestinationError, URI::InvalidURIError, ArgumentError, Resolv::ResolvError
      false
    end

    private

    def parse(url)
      uri = URI.parse(url)
      host_present = !uri.host.nil? && !uri.host.empty?

      unless uri.is_a?(URI::HTTP) && ALLOWED_SCHEMES.include?(uri.scheme) && host_present
        raise BlockedDestinationError, "only http/https URLs with a host are allowed"
      end

      uri
    rescue URI::InvalidURIError
      raise BlockedDestinationError, "malformed URL"
    end

    def resolve!(host)
      # A literal IP address parses directly; a hostname is resolved via DNS.
      return IPAddr.new(host)
    rescue IPAddr::Error
      begin
        address = @resolver.getaddress(host)
        IPAddr.new(address)
      rescue Resolv::ResolvError, IPAddr::Error
        raise BlockedDestinationError, "could not resolve host #{host}"
      end
    end

    def blocked?(ip)
      BLOCKED_RANGES.any? { |range| range.include?(ip) }
    rescue IPAddr::Error
      true
    end
  end
end
