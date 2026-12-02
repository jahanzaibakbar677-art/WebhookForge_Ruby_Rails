require "net/http"
require "uri"
require "json"
require "benchmark"

module Webhooks
  # Performs a single HTTP delivery attempt for a Delivery record: re-checks
  # the destination against SsrfGuard immediately before connecting (closing
  # the DNS-rebinding window between endpoint registration and delivery),
  # signs the payload, sends it, and records the outcome back onto the
  # Delivery row. Raises Webhooks::SsrfGuard::BlockedDestinationError if the
  # destination is unsafe — callers should let that propagate to Active Job
  # so it is logged loudly rather than silently retried.
  class DeliveryAttempt
    DEFAULT_TIMEOUT = ENV.fetch("WEBHOOK_DELIVERY_TIMEOUT_SECONDS", 10).to_i

    def initialize(delivery, ssrf_guard: SsrfGuard.new, timeout: DEFAULT_TIMEOUT)
      @delivery = delivery
      @endpoint = delivery.endpoint
      @event = delivery.event
      @ssrf_guard = ssrf_guard
      @timeout = timeout
    end

    def call
      safe = @ssrf_guard.assert_safe!(@endpoint.url)
      body = payload_json
      signer = HmacSigner.new(@endpoint.signing_secret)
      signed = signer.sign(body)

      response = nil
      duration_ms = Benchmark.realtime { response = send_request(safe[:uri], body, signed) } * 1000

      record_success(response, duration_ms)
    rescue SsrfGuard::BlockedDestinationError => e
      record_failure(0, e.message, 0)
      raise
    rescue Net::OpenTimeout, Net::ReadTimeout
      record_failure(0, "timed out after #{@timeout}s", (@timeout * 1000))
    rescue SocketError, Errno::ECONNREFUSED, Errno::EHOSTUNREACH => e
      record_failure(0, "connection failed: #{e.message}", 0)
    end

    private

    def payload_json
      {
        id: @event.id,
        type: @event.event_type,
        occurred_at: @event.occurred_at.iso8601,
        data: @event.payload
      }.to_json
    end

    def send_request(uri, body, signed)
      http = Net::HTTP.new(uri.host, uri.port)
      http.use_ssl = (uri.scheme == "https")
      http.open_timeout = @timeout
      http.read_timeout = @timeout

      request = Net::HTTP::Post.new(uri.request_uri)
      request["Content-Type"] = "application/json"
      request["X-WebhookForge-Event-Id"] = @event.id.to_s
      request["X-WebhookForge-Signature"] = signed[:header]
      request.body = body

      http.request(request)
    end

    def record_success(response, duration_ms)
      code = response.code.to_i
      ok = code.between?(200, 299)

      @delivery.update!(
        status: ok ? :succeeded : :failed,
        attempt_count: @delivery.attempt_count + 1,
        response_code: code,
        response_body: response.body.to_s.first(10_000),
        duration_ms: duration_ms.round
      )

      ok
    end

    def record_failure(code, message, duration_ms)
      @delivery.update!(
        status: :failed,
        attempt_count: @delivery.attempt_count + 1,
        response_code: code,
        response_body: message,
        duration_ms: duration_ms.round
      )

      false
    end
  end
end
