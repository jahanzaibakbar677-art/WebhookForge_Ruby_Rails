require_relative "boot"

require "rails"
require "active_model/railtie"
require "active_job/railtie"
require "active_record/railtie"
require "action_controller/railtie"
require "rails/test_unit/railtie"

Bundler.require(*Rails.groups)

module Webhookforge
  class Application < Rails::Application
    config.load_defaults 7.1

    # API-only application: no views, no sessions/cookies, no asset pipeline.
    config.api_only = true

    config.active_job.queue_adapter = :solid_queue

    config.autoload_paths += %W[#{config.root}/app/services #{config.root}/app/serializers]

    config.time_zone = "UTC"
    config.active_record.default_timezone = :utc
  end
end
