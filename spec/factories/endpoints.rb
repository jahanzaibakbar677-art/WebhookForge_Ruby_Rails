FactoryBot.define do
  factory :endpoint do
    user
    url { "https://example.com/webhooks/#{SecureRandom.hex(4)}" }
    subscribed_event_types { %w[order.created] }
    active { true }
  end
end
