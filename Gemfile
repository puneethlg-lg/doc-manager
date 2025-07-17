source "https://rubygems.org"

# Bundle edge Rails instead: gem "rails", github: "rails/rails", branch: "main"
gem "rails", "~> 8.0.2"
# The modern asset pipeline for Rails [https://github.com/rails/propshaft]
gem "propshaft"
# Use the Puma web server [https://github.com/puma/puma]
gem "puma", ">= 5.0"
# Use JavaScript with ESM import maps [https://github.com/rails/importmap-rails]
gem "importmap-rails"
# Hotwire's SPA-like page accelerator [https://turbo.hotwired.dev]
gem "turbo-rails"
# Hotwire's modest JavaScript framework [https://stimulus.hotwired.dev]
gem "stimulus-rails"
# Build JSON APIs with ease [https://github.com/rails/jbuilder]
gem "jbuilder"
# For pagination
gem "kaminari"

gem "faraday"
gem "mini_magick"
gem "pdf-reader"
gem "rtesseract"
gem "solid_cable"

# Reduces boot times through caching; required in config/boot.rb
gem "bootsnap", require: false

# Add HTTP asset caching/compression and X-Sendfile acceleration to Puma [https://github.com/basecamp/thruster/]
gem "thruster", require: false
gem "tzinfo-data"

# For AzureStorage service
gem "azure-blob", "~> 0.5.9"
gem "azure-storage-queue", "~> 2.0.4"

gem "aasm"
gem "rubyzip", "~> 2.3"

group :development, :test do
  # See https://guides.rubyonrails.org/debugging_rails_applications.html#debugging-with-the-debug-gem
  gem "debug", platforms: %i[mri windows], require: "debug/prelude"

  # Static analysis for security vulnerabilities [https://brakemanscanner.org/]
  gem "brakeman", require: false

  gem "pry"
  gem "rubocop", require: false
  gem "rubocop-minitest", require: false
  gem "rubocop-rails", require: false
  gem "solargraph"
end

group :development do
  # Use console on exceptions pages [https://github.com/rails/web-console]
  gem "web-console"
end

group :test do
  # Use system testing [https://guides.rubyonrails.org/testing.html#system-testing]
  gem "capybara"
  gem "minitest"
  gem "mocha"
  gem "selenium-webdriver"
  gem "shoulda-context"
  gem "simplecov", require: false
  gem "webmock"
end

gem "oauth2", "~> 2.0"

gem "omniauth-oauth2", "~> 1.8"

gem "omniauth-rails_csrf_protection", "~> 1.0"

gem "rack-cors", "~> 2.0"

gem "pg", "~> 1.5"

gem "google-protobuf"
gem "prometheus-client"
gem "rename", "~> 1.1"
# The latest sidekiq gem requires redis 7 which is currently not widely supported by azure.
gem "sidekiq", "~> 6.5"
gem "sidekiq-cron"
gem "snappy"
