class Rack::Attack
  throttle("requests by ip", limit: ENV.fetch("RATE_LIMIT_PER_MINUTE", 60).to_i, period: 1.minute) do |request|
    request.ip unless request.path.start_with?("/up")
  end

  throttle("logins by ip", limit: 10, period: 1.minute) do |request|
    request.ip if request.path == "/api/v1/sessions" && request.post?
  end

  self.throttled_responder = lambda do |request|
    [429, { "Content-Type" => "application/json" }, [{ error: "rate_limited" }.to_json]]
  end
end
