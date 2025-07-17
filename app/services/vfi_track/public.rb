require "singleton"
require "json"

module VfiTrack
  class Public < Base
    include Singleton

    def get(path, query: {})
      connection.get(path, query)
    rescue StandardError => e
      Rails.logger.error "[#{e.class.name}] #{e.message}"
      raise
    end
  end
end
