require "faraday"

class PushMetricsJob < ApplicationJob
  queue_as :low

  # Parse ALL metrics from Prometheus exposition format (counters, gauges, histograms, summaries)
  def parse_all_metrics(metrics_text, custom_labels = {})
    timeseries = []
    metric_line = /^([a-zA-Z_:][a-zA-Z0-9_:]*)(?:\{([^}]*)\})?\s+([eE0-9.\+\-]+)(?:\s+\d+)?$/

    metrics_text.each_line do |line|
      line.strip!
      next if line.empty? || line.start_with?("#")

      next unless (match = metric_line.match(line))

      name = match[1]
      labels_str = match[2]
      value = match[3].to_f

      labels = {}
      labels_str&.split(",")&.each do |pair|
        k, v = pair.split("=")
        labels[k.strip.to_sym] = v.tr('"', "")
      end

      # Attach your custom/global labels
      labels.merge!(custom_labels.transform_keys(&:to_sym))

      timeseries << { name: name, labels: labels, value: value }
    end
    timeseries
  end

  def perform
    # Fetch metrics from the /metrics endpoint
    metrics_url = ENV.fetch("METRICS_URL", "http://localhost/metrics")
    metrics_response = Faraday.get(metrics_url)
    raise "Failed to fetch metrics: #{metrics_response.status}" unless metrics_response.success?

    metrics_text = metrics_response.body

    # Attach your custom labels here
    custom_labels = {
      provider: "azure",
      region: "eastus2",
      env: ENV.fetch("MOP_APP_ENV", "prod"),
      app: "cipdocmanager",
      product_id: "A3377",
    }

    metric_array = parse_all_metrics(metrics_text, custom_labels)

    # Use MetricsPusher to push metrics
    pusher = Services::MetricsPusher.new(
      client_id: ENV.fetch("MOP_USER_ID", nil),
      client_secret: ENV.fetch("MOP_PASSWORD", nil),
      tenant_id: ENV.fetch("MOP_TENANTID", nil),
      url: ENV.fetch("PROMETHEUS_PUSH_URL", nil),
    )

    pusher.push_remote_write(metric_array)
  end
end
