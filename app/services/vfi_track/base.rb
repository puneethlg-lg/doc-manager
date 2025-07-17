require "faraday"

module VfiTrack
  class Base
    def connection
      # If you are running on docker, hardcode this url to http://vfi-track-local:3000
      @connection ||= Faraday.new(url: ENV.fetch("VFI_OAUTH_URL",
                                                 "http://localhost:3000")) do |conn|
        conn.headers = {
          "Accept" => "application/json",
          "Content-Type" => "application/json",
          "Authorization" => "Token token=integration:#{ENV.fetch('VFI_TRACK_API_TOKEN', 'token')}",
          "X-Requestor" => ENV.fetch("AKAMAI_HEADER_KEY", "akamai_header_key"),
        }
        conn.options.timeout = 10
        conn.options.open_timeout = 5
        conn.adapter Faraday.default_adapter
      end
    end
  end
end
