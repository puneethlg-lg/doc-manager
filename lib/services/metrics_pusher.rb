# frozen_string_literal: true

require "faraday"
require "snappy"
require_relative "../remote_pb"
require_relative "azure_auth_service"
require "base64"

module Services
  class MetricsPusher
    def initialize(client_id:, client_secret:, tenant_id:, url:)
      @client_id = client_id
      @client_secret = client_secret
      @tenant_id = tenant_id
      @url = url
    end

    # metrics: array of hashes like:
    # [{labels: {method: "GET", path: "/", status: "200"}, value: 205.0}, ...]
    def push_remote_write(metrics)
      Rails.logger.info("Metrics input: #{metrics.inspect} (class: #{metrics.class})")
      unless metrics.is_a?(Array)
        raise ArgumentError, "Expected metrics to be an Array, got #{metrics.class}"
      end

      valid_metrics, invalid_metrics = partition_metrics(metrics)
      Rails.logger.info(
        "Valid metrics count: #{valid_metrics.size}, " \
        "Invalid metrics count: #{invalid_metrics.size}",
      )

      now = (Time.now.to_f * 1000).to_i
      timeseries = build_timeseries(valid_metrics, now)

      req = RemotePb::Prometheus::WriteRequest.new(timeseries: timeseries)
      data = RemotePb::Prometheus::WriteRequest.encode(req)
      compressed = Snappy.deflate(data)

      # Save the compressed request body to a file for inspection
      File.binwrite("/home/test.bin", compressed)
      Rails.logger.info("Saved request body to /home/test.bin, size=#{compressed.bytesize}")
      Rails.logger.info("Base64 test.bin: #{Base64.strict_encode64(compressed)}")

      bearer_token = Services::AzureAuthService.fetch_bearer_token(
        @client_id, @client_secret, @tenant_id
      )
      Rails.logger.info("Using bearer token: #{bearer_token[0..20]}...")

      connection = Faraday.new do |f|
        f.response :logger # Log request/response details
        f.adapter Faraday.default_adapter
      end

      response = connection.post(@url) do |faraday_req|
        faraday_req.headers["Content-Type"] = "application/x-protobuf"
        faraday_req.headers["Content-Encoding"] = "snappy"
        faraday_req.headers["X-Prometheus-Remote-Write-Version"] = "0.1.0"
        faraday_req.headers["Authorization"] = "Bearer #{bearer_token}"
        faraday_req.headers["X-Mimir-SkipLabelNameValidation"] = "true"
        faraday_req.body = compressed
      end

      unless response.success?
        Rails.logger.error(
          "Failed to push metrics: #{response.status} - #{response.body}",
        )
        raise "Failed to push metrics: #{response.status} - #{response.body}"
      end

      Rails.logger.info("Metrics pushed successfully!")
    end

    private

    def partition_metrics(metrics)
      valid = []
      invalid = []
      metrics.each do |m|
        if m.is_a?(Hash) && m[:labels].is_a?(Hash) && m.key?(:value)
          valid << m
        else
          invalid << m
        end
      end
      [valid, invalid]
    end

    def build_timeseries(valid_metrics, now)
      label_class = Google::Protobuf::DescriptorPool.generated_pool
                                                    .lookup("prometheus.Label").msgclass
      timeseries_class = Google::Protobuf::DescriptorPool.generated_pool
                                                         .lookup("prometheus.TimeSeries").msgclass
      sample_class = Google::Protobuf::DescriptorPool.generated_pool
                                                     .lookup("prometheus.Sample").msgclass

      valid_metrics.map do |m|
        labels = [
          label_class.new(name: "__name__", value: m[:name]), # Use the metric's actual name!
        ] + m[:labels].map { |k, v| label_class.new(name: k.to_s, value: v.to_s) }

        timeseries_class.new(
          labels: labels,
          samples: [
            sample_class.new(
              value: m[:value].to_f,
              timestamp: now,
            ),
          ],
        )
      end
    end
  end
end
