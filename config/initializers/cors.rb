Rails.application.config.middleware.insert_before 0, Rack::Cors do
  allow do
    if Rails.env.production?
      origins ENV.fetch("VFI_OAUTH_URL", "https://vfitrack.net")
    else
      origins "http://localhost:3000", "http://127.0.0.1:3000"
    end

    resource "*",
      headers: :any,
      methods: [ :get, :post, :put, :patch, :delete, :options, :head ],
      credentials: true,
      max_age: 86400
  end
end
