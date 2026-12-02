FactoryBot.define do
  factory :event do
    user
    event_type { "order.created" }
    payload { { order_id: 123 } }
  end
end
