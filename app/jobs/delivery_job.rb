# Delivers a single webhook Delivery, retrying with exponential backoff on
# failure up to Webhooks::BackoffCalculator::DEFAULT_MAX_ATTEMPTS attempts,
# after which the delivery is marked :abandoned rather than retried forever.
#
# Duplicate-delivery prevention: DeliveryJob is only ever enqueued once per
# Delivery row (from Event#fan_out_to_subscribed_endpoints and from the
# manual retry action), and it re-checks the row's status before doing any
# work, so a Delivery that has already reached a terminal state (succeeded/
# abandoned) silently no-ops instead of delivering twice if a duplicate job
# is ever enqueued by a bug or at-least-once queue redelivery.
class DeliveryJob < ApplicationJob
  queue_as :deliveries

  discard_on ActiveJob::DeserializationError

  def perform(delivery_id)
    delivery = Delivery.find_by(id: delivery_id)
    return if delivery.nil? || delivery.terminal?

    delivery.update!(status: :processing) if delivery.pending?

    backoff = Webhooks::BackoffCalculator.new
    succeeded = Webhooks::DeliveryAttempt.new(delivery).call
    delivery.reload

    return if succeeded

    if backoff.exhausted?(delivery.attempt_count)
      delivery.update!(status: :abandoned)
    else
      delay = backoff.delay_for(delivery.attempt_count)
      DeliveryJob.set(wait: delay.seconds).perform_later(delivery.id)
    end
  rescue Webhooks::SsrfGuard::BlockedDestinationError => e
    delivery&.update!(status: :abandoned, response_body: "blocked destination: #{e.message}")
  end
end
