require "prometheus/client"
require "prometheus/client/formats/text"

class MetricsMiddleware
  def initialize(app)
    @app = app
    @registry = Prometheus::Client.registry

    # HTTP request counter
    @http_requests_total = @registry.counter(
      :http_requests_total,
      docstring: "A counter of HTTP requests made",
      labels: %i[method path status],
    )

    # HTTP 4xx and 5xx counters
    @http_requests_4xx_total = @registry.counter(
      :http_requests_4xx_total,
      docstring: "Total HTTP requests returning 4xx status codes",
      labels: %i[method path],
    )
    @http_requests_5xx_total = @registry.counter(
      :http_requests_5xx_total,
      docstring: "Total HTTP requests returning 5xx status codes",
      labels: %i[method path],
    )

    # Page 0: Per-endpoint response time histogram (for all APIs)
    @http_response_time_seconds = @registry.histogram(
      :http_response_time_seconds,
      docstring: "HTTP response time for each endpoint in seconds",
      labels: %i[method path status],
    )

    # Inflight HTTP requests gauge
    @http_requests_inflight = @registry.gauge(
      :http_requests_inflight,
      docstring: "Current number of inflight HTTP requests",
      labels: %i[method path],
    )

    # Page 0: Metrics endpoint specific
    @metrics_response_time = @registry.histogram(
      :metrics_response_time_seconds,
      docstring: "Response time for the /metrics endpoint in seconds",
      labels: [:method],
    )
    @metrics_request_count = @registry.counter(
      :metrics_request_count_total,
      docstring: "Total number of requests to the /metrics endpoint",
      labels: [:method],
    )
    @metrics_error_count = @registry.counter(
      :metrics_error_count_total,
      docstring: "Total number of errors for the /metrics endpoint",
      labels: [:method],
    )

    # CPU and Memory gauges (update these yourself in your app if possible)
    @cpu_usage = @registry.gauge(
      :cpu_usage_percentage,
      docstring: "CPU usage percentage",
    )
    @memory_usage = @registry.gauge(
      :memory_usage_bytes,
      docstring: "Memory usage in bytes",
    )

    # Optional: App version
    @app_version = @registry.gauge(
      :app_version_info,
      docstring: "App version label as a metric",
      labels: [:version],
    )
    # Set once, e.g. in initializer:
    @app_version.set(1, labels: { version: ENV["APP_VERSION"] || "unknown" })
  end

  def call(env)
    if env["PATH_INFO"] == "/metrics"
      start_time = Time.now

      begin
        @metrics_request_count.increment(labels: { method: env["REQUEST_METHOD"] })
        response = [200, { "Content-Type" => "text/plain" },
                    [Prometheus::Client::Formats::Text.marshal(@registry)]]
        duration = Time.now - start_time
        @metrics_response_time.observe(duration, labels: { method: env["REQUEST_METHOD"] })
        response
      rescue StandardError => e
        @metrics_error_count.increment(labels: { method: env["REQUEST_METHOD"] })
        raise e
      end
    else
      # API call metrics for all endpoints
      method = env["REQUEST_METHOD"]
      path = env["PATH_INFO"]

      # Inflight gauge
      @http_requests_inflight.increment(labels: { method:, path: })

      start_time = Time.now
      status, headers, response = @app.call(env)
      duration = Time.now - start_time

      status_code = status.to_i

      # Decrement inflight after the request is complete
      @http_requests_inflight.decrement(labels: { method:, path: })

      # Record metrics
      @http_requests_total.increment(labels: { method:, path:, status: status_code })
      @http_response_time_seconds.observe(duration, labels: { method:, path:, status: status_code })

      if status_code.between?(400, 499)
        @http_requests_4xx_total.increment(labels: { method:, path: })
      elsif status_code.between?(500, 599)
        @http_requests_5xx_total.increment(labels: { method:, path: })
      end

      # (Optional) CPU/memory metrics update here if you have logic to sample them

      # Optionally, push metrics to remote endpoint here

      [status, headers, response]
    end
  end
end
