# Realistic seed data for local development / demos.
# Run with: bin/rails db:seed

user = User.find_or_create_by!(email: "demo@webhookforge.dev") do |u|
  u.password = "DemoPassword123"
end

api_key = user.api_keys.find_or_create_by!(name: "Local development key")
puts "Demo API key (shown once): #{api_key.plaintext_token}" if api_key.plaintext_token

endpoint = user.endpoints.find_or_create_by!(url: "https://example.com/webhooks/incoming") do |e|
  e.subscribed_event_types = %w[order.created order.updated payment.succeeded]
end

5.times do |n|
  user.events.create!(
    event_type: "order.created",
    payload: { order_id: 1000 + n, total_cents: 1999 + (n * 500), currency: "usd" }
  )
end

puts "Seeded user=#{user.email} endpoint=#{endpoint.url} events=#{user.events.count}"
