require "securerandom"

class Endpoint < ApplicationRecord
  SUPPORTED_EVENT_TYPES = %w[
    order.created order.updated order.cancelled
    payment.succeeded payment.failed
    user.created user.deleted
  ].freeze

  belongs_to :user
  has_many :deliveries, dependent: :destroy

  before_validation :generate_signing_secret, on: :create
  before_validation :normalize_event_types

  validates :url, presence: true
  validate :url_is_safe_and_well_formed
  validate :subscribed_event_types_are_supported

  scope :active, -> { where(active: true) }

  def subscribes_to?(event_type)
    active? && subscribed_event_types.include?(event_type)
  end

  private

  def generate_signing_secret
    self.signing_secret ||= "whsec_#{SecureRandom.hex(32)}"
  end

  def normalize_event_types
    self.subscribed_event_types = Array(subscribed_event_types).map(&:to_s).uniq
  end

  def url_is_safe_and_well_formed
    return if url.blank? # presence validator reports this separately

    Webhooks::SsrfGuard.new.assert_safe!(url)
  rescue Webhooks::SsrfGuard::BlockedDestinationError => e
    errors.add(:url, "is not an allowed destination (#{e.message})")
  end

  def subscribed_event_types_are_supported
    unsupported = Array(subscribed_event_types) - SUPPORTED_EVENT_TYPES
    errors.add(:subscribed_event_types, "includes unsupported type(s): #{unsupported.join(', ')}") if unsupported.any?
  end
end
