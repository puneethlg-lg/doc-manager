module VfiTrack
  class BrokerReferenceFetcher < Base
    def self.find_broker_references(bl_number, customer_number)
      response = VfiTrack::Public.instance.get(
        "/api/v1/entries/broker_references",
        query: {
          bl_number: bl_number,
          customer_number: customer_number,
        },
      )

      unless response.success?
        Rails.logger.error(
          "Failed to fetch broker references for BL #{bl_number}, customer #{customer_number}. " \
          "Status: #{response.status}, Body: #{response.body}",
        )
        return []
      end

      parsed_response = JSON.parse(response.body)
      parsed_response["broker_references"] || []
    rescue StandardError => e
      Rails.logger.error("Error fetching broker references: #{e.message}")
      []
    end
  end
end
