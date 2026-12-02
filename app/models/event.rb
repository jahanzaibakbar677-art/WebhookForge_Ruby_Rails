class Event < ApplicationRecord
  belongs_to :user
  has_many :deliveries, dependent: :destroy

  before_validation :set_occurred_at, on: :create

  validates :event_type, presence: true, inclusion: { in: Endpoint::SUPPORTED_EVENT_TYPES }
  validates :payload, presence: true

  after_create_commit :fan_out_to_subscribed_endpoints

  private

  def set_occurred_at
    self.occurred_at ||= Time.current
  end

  # Creates one Delivery (and enqueues one DeliveryJob) per endpoint the
  # owning user has that is active and subscribed to this event's type.
  # Scoped to the event's own user so one tenant's event can never fan out
  # to another tenant's endpoints.
  def fan_out_to_subscribed_endpoints
    user.endpoints.active.find_each do |endpoint|
      next unless endpoint.subscribes_to?(event_type)

      delivery = deliveries.create!(endpoint: endpoint, status: :pending)
      DeliveryJob.perform_later(delivery.id)
    end
  end
end
