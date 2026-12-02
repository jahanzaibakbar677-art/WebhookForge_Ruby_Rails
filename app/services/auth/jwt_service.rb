# frozen_string_literal: true

require "jwt"

module Auth
  # Issues and decodes short-lived HS256 JWTs used for the session-based
  # (email/password) login flow. Day-to-day API access is expected to use
  # long-lived API keys (see ApiKey) rather than JWTs.
  class JwtService
    class TokenError < StandardError; end

    ALGORITHM = "HS256"

    def self.secret
      ENV.fetch("JWT_SECRET") { Rails.application.secret_key_base }
    end

    def self.expiration_minutes
      ENV.fetch("JWT_EXPIRATION_MINUTES", 60).to_i
    end

    def self.encode(user_id:)
      payload = {
        sub: user_id,
        iat: Time.now.to_i,
        exp: Time.now.to_i + (expiration_minutes * 60)
      }

      JWT.encode(payload, secret, ALGORITHM)
    end

    def self.decode(token)
      decoded = JWT.decode(token, secret, true, algorithm: ALGORITHM).first
      decoded.with_indifferent_access
    rescue JWT::ExpiredSignature
      raise TokenError, "token expired"
    rescue JWT::DecodeError
      raise TokenError, "invalid token"
    end
  end
end
