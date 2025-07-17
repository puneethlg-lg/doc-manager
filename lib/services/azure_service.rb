require "azure/storage/queue"
require "faraday"
require "json"

module Services
  module AzureService
    def create_azure_blob_client(container_name)
      if Rails.env.development? || Rails.env.test?
        azurite_config = Rails.configuration.active_storage.service_configurations["azurite"]
        azure_blob_client ||= ::AzureBlob::Client.new(
          account_name: azurite_config["storage_account_name"],
          access_key: azurite_config["storage_access_key"],
          host: azurite_config["storage_blob_host"],
          container: container_name,
        )
      else
        azure_blob_client ||= ::AzureBlob::Client.new(
          account_name: Rails.configuration
          .active_storage
          .service_configurations["azure"]["storage_account_name"],
          use_managed_identities: true,
          container: container_name,
        )
      end
      azure_blob_client
    end

    def create_azure_queue_client
      azure_queue_client ||= if Rails.env.development? || Rails.env.test?
                               ::Azure::Storage::Queue::QueueService.create(
                                 {
                                   use_development_storage: true,
                                   development_storage_proxy_uri: "http://host.docker.internal",
                                 },
                               )
                             else
                               ::Azure::Storage::Queue::QueueService.create(
                                 {
                                   storage_account_name: Rails.configuration
                                   .active_storage
                                   .service_configurations["azure"]["storage_account_name"],
                                   signer: token_signer,
                                 },
                               )
                             end
      azure_queue_client
    end

    private

    def token_signer
      access_token = token
      token_credential = ::Azure::Storage::Common::Core::TokenCredential.new access_token
      ::Azure::Storage::Common::Core::Auth::TokenSigner.new token_credential
    end

    def token
      return @token if @token && !token_expired?

      identity_endpoint = ENV.fetch("IDENTITY_ENDPOINT", nil)
      identity_header = ENV.fetch("IDENTITY_HEADER", nil)

      res = Faraday.get(identity_endpoint) do |req|
        req.headers["X-IDENTITY-HEADER"] = identity_header
        req.params = {
          "api-version" => "2019-08-01",
          "resource" => "https://storage.azure.com",
        }
      end

      Rails.logger.tagged("AzureBlobAuth") do |logger|
        logger.debug("Token Response Status: #{res.status}")
      end

      response_body = JSON.parse(res.body)
      @token = response_body["access_token"]
      @token_expires_at = Time.now + response_body["expires_in"].to_i

      Rails.logger.tagged("AzureBlobAuth") do |logger|
        logger.info("Successfully obtained managed identity token")
        logger.debug("Token expiration: #{@token_expires_at}")
      end

      @token
    rescue StandardError => e
      Rails.logger.tagged("AzureBlobAuth") do |logger|
        logger.error("Failed to obtain token: #{e.message}")
        logger.error(e.backtrace.join("\n"))
      end
      raise
    end

    def token_expired?
      @token_expires_at.nil? || @token_expires_at <= Time.now
    end
  end
end
