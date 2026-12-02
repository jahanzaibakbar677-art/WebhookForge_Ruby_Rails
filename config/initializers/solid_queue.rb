# Solid Queue persists jobs to the primary Postgres database by default.
# A dedicated `queue` database can be configured later via
# config/database.yml's `queue:` key once the project outgrows a shared
# database for app data and job storage.
Rails.application.config.solid_queue.connects_to = { database: { writing: :primary } } if defined?(SolidQueue)
