module VfiTrack
  class UserFetcher < Base
    def self.find_user_by_email(email)
      response = VfiTrack::Public.instance.get(
        "/api/v1/users/find_by_email",
        query: {
          email: email,
        },
      )

      unless response.success?
        Rails.logger.error("Failed to fetch user by email #{email}. ")
        return nil
      end

      parsed_response = JSON.parse(response.body)
      parsed_response["user"] || nil
    rescue StandardError => e
      Rails.logger.error("Error fetching user: #{e.message}")
      raise
    end
  end
end
