require "faraday"
require "json"

module Services
  class AzureAuthService
    def self.fetch_bearer_token(client_id, client_secret, _tenant_id)
      url = "https://login.microsoftonline.com/05d75c05-fa1a-42e7-9cf1-eb416c396f2d/oauth2/v2.0/token"
      response = Faraday.post(url) do |req|
        req.headers["Content-Type"] = "application/x-www-form-urlencoded"
        req.body = {
          grant_type: "client_credentials",
          client_id: client_id,
          client_secret: client_secret,
          # !! This is the important fix:
          scope: "api://ingestion.pensieve/.default",
        }.to_query
      end

      unless response.success?
        raise "Failed to fetch bearer token: #{response.status} - #{response.body}"
      end

      JSON.parse(response.body)["access_token"]
    end
  end
end
