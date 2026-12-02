# frozen_string_literal: true

module Webhooks
  # Computes exponential backoff delays (with jitter) for retrying failed
  # webhook deliveries, and decides when an endpoint has exhausted its
  # configured attempt budget. Pure logic, no ActiveRecord dependency.
  class BackoffCalculator
    DEFAULT_BASE_SECONDS = 5
    DEFAULT_MAX_SECONDS = 3600
    DEFAULT_MAX_ATTEMPTS = 8

    def initialize(base_seconds: DEFAULT_BASE_SECONDS, max_seconds: DEFAULT_MAX_SECONDS,
                   max_attempts: DEFAULT_MAX_ATTEMPTS, rng: Random.new)
      @base_seconds = base_seconds
      @max_seconds = max_seconds
      @max_attempts = max_attempts
      @rng = rng
    end

    # attempt_number is 1-indexed (the attempt that just failed).
    # Returns the number of seconds to wait before the next attempt.
    def delay_for(attempt_number)
      raise ArgumentError, "attempt_number must be >= 1" if attempt_number < 1

      exponential = @base_seconds * (2**(attempt_number - 1))
      capped = [exponential, @max_seconds].min
      jitter = @rng.rand(0..(capped * 0.2).to_i)

      capped + jitter
    end

    def exhausted?(attempt_number)
      attempt_number >= @max_attempts
    end

    def max_attempts
      @max_attempts
    end
  end
end
