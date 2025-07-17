module VfiTrack
  class BrokerReferenceValidator < Base
    def self.valid?(customer_number, broker_reference)
      response = VfiTrack::Public.instance.get(
        "/api/v1/entries/exists",
        query: {
          customer_number: customer_number,
          broker_reference: broker_reference,
        },
      )

      parsed_response = JSON.parse(response.body)
      if response.success?
        parsed_response["exists"] == true
      else
        Rails.logger.info("VfiTrack::BrokerReferenceValidator #{parsed_response['errors']}, " \
                          "broker_reference: #{broker_reference},  " \
                          "customer_number: #{customer_number}")
        false
      end
    rescue StandardError => e
      Rails.logger.error("VfiTrack::BrokerReferenceValidator exception: #{e.message}")
      false
    end
  end
end
