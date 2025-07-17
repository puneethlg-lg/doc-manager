require "uri"

configuration = Rails.application.config_for(:redis).deep_symbolize_keys

redis_connection = {
  host: configuration[:server],
  port: configuration[:port],
  password: URI.encode_www_form_component(configuration[:password])
}

# Update to database number 5 since vfitrack is using 0
redis_url = "redis://#{redis_connection[:host]}:#{redis_connection[:port]}/5"
redis_url = "redis://:#{redis_connection[:password]}@#{redis_connection[:host]}:#{redis_connection[:port]}/5" if redis_connection[:password].present?


Sidekiq.configure_client do |config|
  config.redis = { url: redis_url }
end

Sidekiq.configure_server do |config|
  config.redis = { url: redis_url }

  config.logger = Sidekiq::Logger.new($stdout)
  config.logger.formatter = Sidekiq::Logger::Formatters::JSON.new
  config.logger.level = Logger::INFO
end
