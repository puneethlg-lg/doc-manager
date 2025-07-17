require "omniauth-oauth2"
require "omni_auth/strategies/vfitrack"

Rails.application.config.middleware.use OmniAuth::Builder do
  provider :vfitrack
end

OmniAuth::AuthenticityTokenProtection.default_options(key: "csrf.token", authenticity_param: "_csrf")
