# WebhookForge

A webhook management and reliable event-delivery platform: register
outbound webhook endpoints, publish events, and let WebhookForge handle
signing, delivery, retries with exponential backoff, and delivery history
— so client applications never have to implement a webhook sender
themselves.

## Stack

- Ruby 3.3 / Ruby on Rails 7.1 (API-only)
- PostgreSQL 16 (UUID primary keys, `jsonb` event payloads, `array`/GIN
  indexes for subscribed event types)
- Active Job + Solid Queue for background delivery processing
- RSpec, FactoryBot, WebMock, Shoulda Matchers for testing
- OpenAPI 3.0 (`openapi/webhookforge_openapi.yaml`)
- Docker + Docker Compose (app, Postgres, Solid Queue worker)

## Architecture

```
Client ──POST /api/v1/events──▶ EventsController
                                      │ event.save! (after_create_commit)
                                      ▼
                        fan out: one Delivery row + DeliveryJob
                        per endpoint owned by the same user that
                        is active() and subscribes_to?(event_type)
                                      │
                                      ▼
                        DeliveryJob (Solid Queue, queue "deliveries")
                           │
                           ├─ re-checks delivery.terminal? (no-ops on duplicate jobs)
                           ├─ Webhooks::SsrfGuard#assert_safe! (re-resolves DNS
                           │    fresh — closes the registration→delivery
                           │    DNS-rebinding window)
                           ├─ Webhooks::HmacSigner#sign (HMAC-SHA256,
                           │    X-WebhookForge-Signature: t=...,v1=...)
                           ├─ HTTP POST via Net::HTTP
                           └─ on failure: Webhooks::BackoffCalculator decides
                                the next retry delay, or marks the delivery
                                `abandoned` once max_attempts is reached
```

Multi-tenancy: every query that reads `Endpoint`, `Event`, or `Delivery`
rows is scoped through `current_user.endpoints` / `current_user.events`
(see `app/controllers/api/v1/*_controller.rb`), so one user's records are
structurally unreachable from another user's session — not just filtered
after the fact.

## Core features

1. **Auth** — email/password registration & login (bcrypt via
   `has_secure_password`, JWT issued on login) *and* long-lived API keys
   (`wf_live_...`, SHA-256-digested at rest, shown once at creation) for
   server-to-server use. `role` enum (`member`/`admin`) for future
   admin-only endpoints.
2. **Endpoints** — register/update/list/deactivate; each gets its own
   generated `signing_secret`; `subscribed_event_types` is a Postgres
   array with a GIN index; registration is rejected if the URL resolves
   to a private/loopback/link-local/reserved address (`Webhooks::SsrfGuard`).
3. **Events** — typed (`Endpoint::SUPPORTED_EVENT_TYPES`), `jsonb` payload,
   fan out to every matching endpoint on creation.
4. **Delivery** — HMAC-SHA256-signed POST with a timestamp in the signed
   string (replay protection), `X-WebhookForge-Event-Id` /
   `X-WebhookForge-Signature` headers.
5. **Reliability** — Solid Queue background processing; exponential
   backoff with jitter (`Webhooks::BackoffCalculator`); a DB-level unique
   index on `(event_id, endpoint_id)` plus a job-level terminal-state check
   prevent duplicate deliveries; `abandoned` status once attempts are
   exhausted instead of retrying forever; request/connect timeouts.
6. **Delivery management** — history with response code/body/duration,
   manual `/retry` for `failed`/`abandoned` deliveries, pagination (Pagy).
7. **Dashboard** — endpoint/event counts, delivery status breakdown,
   success rate, recent activity.
8. **Security** — Rack::Attack IP-based rate limiting (global + a tighter
   login-specific throttle), centralized JSON error rendering, SSRF guard
   re-checked at delivery time (not just registration time), API keys
   stored as digests only, DB transactions/foreign keys/indexes throughout.

## Local development

```bash
cp .env.example .env            # fill in JWT_SECRET, etc.
bin/setup                       # bundle install + db:prepare
bin/rails server                # http://localhost:3000
bin/rails solid_queue:start     # in a second terminal, to process deliveries
```

Or via Docker:

```bash
docker compose up --build
```

## Testing

```bash
bundle exec rspec
```

See `PROJECT_REPORT.md` for exactly which of the above were actually run
in the build sandbox that produced this project, and which were written
but could not be executed there (with the reasons why).

## API documentation

The full OpenAPI 3.0 spec is at `openapi/webhookforge_openapi.yaml`
(validated as well-formed YAML in CI; see PROJECT_REPORT.md). `rswag-ui`
is included in the Gemfile to serve it as interactive Swagger UI at
`/api-docs` once the app is running.

## Verifying a received webhook (for API consumers)

```ruby
header = request.headers["X-WebhookForge-Signature"] # "t=<unix_ts>,v1=<hex_hmac>"
signer = Webhooks::HmacSigner.new(your_endpoint_signing_secret)
signer.verify!(request.raw_post, header) # raises Webhooks::HmacSigner::InvalidSignatureError if invalid or replayed
```
