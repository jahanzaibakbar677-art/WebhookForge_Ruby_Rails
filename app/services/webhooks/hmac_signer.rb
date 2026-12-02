# frozen_string_literal: true

require "openssl"

module Webhooks
  # Signs outgoing webhook payloads with HMAC-SHA256, and verifies inbound
  # signatures on the receiving end. Pure logic, no ActiveRecord dependency,
  # so it can be unit tested in isolation from the rest of the Rails app.
  #
  # Signed string format mirrors Stripe/GitHub-style webhook signing:
  #   signed_payload = "#{timestamp}.#{raw_json_body}"
  #   signature      = hexdigest(HMAC-SHA256(secret, signed_payload))
  #
  # Including the timestamp in the signed string (and rejecting old
  # timestamps on verification) defeats replay attacks even if a signature
  # is intercepted.
  class HmacSigner
    DEFAULT_TOLERANCE_SECONDS = 300

    class InvalidSignatureError < StandardError; end

    def initialize(secret)
      raise ArgumentError, "secret must be present" if secret.nil? || secret.empty?

      @secret = secret
    end

    # Returns {signature:, timestamp:, header:} for the given raw JSON string.
    def sign(raw_body, timestamp: Time.now.to_i)
      signed_payload = "#{timestamp}.#{raw_body}"
      digest = OpenSSL::HMAC.hexdigest(OpenSSL::Digest.new("sha256"), @secret, signed_payload)

      {
        signature: digest,
        timestamp: timestamp,
        header: "t=#{timestamp},v1=#{digest}"
      }
    end

    # Parses a "t=...,v1=..." header into a {timestamp:, signature:} hash.
    def parse_header(header)
      parts = header.to_s.split(",").each_with_object({}) do |part, acc|
        key, value = part.split("=", 2)
        acc[key] = value
      end

      {
        timestamp: parts["t"]&.to_i,
        signature: parts["v1"]
      }
    end

    # Verifies a signature header against a raw body. Raises InvalidSignatureError
    # with a specific reason on failure; returns true on success.
    def verify!(raw_body, header, tolerance: DEFAULT_TOLERANCE_SECONDS, now: Time.now.to_i)
      parsed = parse_header(header)
      raise InvalidSignatureError, "malformed signature header" if parsed[:timestamp].nil? || parsed[:signature].nil?

      if (now - parsed[:timestamp]).abs > tolerance
        raise InvalidSignatureError, "timestamp outside tolerance window"
      end

      expected = sign(raw_body, timestamp: parsed[:timestamp])[:signature]

      unless secure_compare(expected, parsed[:signature])
        raise InvalidSignatureError, "signature mismatch"
      end

      true
    end

    def verify(raw_body, header, tolerance: DEFAULT_TOLERANCE_SECONDS, now: Time.now.to_i)
      verify!(raw_body, header, tolerance: tolerance, now: now)
    rescue InvalidSignatureError
      false
    end

    private

    # Constant-time comparison to avoid leaking signature bytes via timing.
    def secure_compare(a, b)
      return false unless a.bytesize == b.bytesize

      left = a.unpack("C*")
      right = b.unpack("C*")
      result = 0
      left.each_with_index { |byte, i| result |= byte ^ right[i] }
      result.zero?
    end
  end
end
