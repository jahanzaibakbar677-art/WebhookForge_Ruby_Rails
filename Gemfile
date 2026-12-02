source "https://rubygems.org"

ruby "3.3.6"

gem "rails", "~> 7.1.3"
gem "pg", "~> 1.5"
gem "puma", "~> 6.4"
gem "bootsnap", require: false

# Background jobs
gem "solid_queue", "~> 0.3"

# Auth
gem "bcrypt", "~> 3.1.20"
gem "jwt", "~> 2.8"

# Rate limiting
gem "rack-attack", "~> 6.7"

# API docs
gem "rswag-api", "~> 2.13"
gem "rswag-ui", "~> 2.13"

# Pagination
gem "pagy", "~> 6.2"

group :development, :test do
  gem "rspec-rails", "~> 6.1"
  gem "factory_bot_rails", "~> 6.4"
  gem "faker", "~> 3.3"
  gem "rswag-specs", "~> 2.13"
  gem "dotenv-rails", "~> 3.1"
  gem "webmock", "~> 3.23"
end

group :development do
  gem "listen", "~> 3.9"
end

group :test do
  gem "shoulda-matchers", "~> 6.2"
  gem "database_cleaner-active_record", "~> 2.2"
  gem "simplecov", require: false
end
