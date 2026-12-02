require "securerandom"
require "digest"

class ApiKey < ApplicationRecord
  TOKEN_PREFIX = "wf_live_"

  belongs_to :user

  before_create :generate_token

  scope :active, -> { where(revoked_at: nil) }

  validates :name, presence: true

  attr_reader :plaintext_token

  # Generates and persists a new key, returning the model with the
  # one-time plaintext token available via #plaintext_token. The token
  # itself is never stored — only its SHA-256 digest — so it cannot be
  # recovered from the database after creation.
  def self.find_by_token(token)
    return nil if token.blank?

    active.find_by(token_digest: digest(token))
  end

  def self.digest(raw_token)
    Digest::SHA256.hexdigest(raw_token)
  end

  def revoke!
    update!(revoked_at: Time.current)
  end

  def revoked?
    revoked_at.present?
  end

  private

  def generate_token
    raw = "#{TOKEN_PREFIX}#{SecureRandom.hex(24)}"
    @plaintext_token = raw
    self.token_digest = self.class.digest(raw)
  end
end
