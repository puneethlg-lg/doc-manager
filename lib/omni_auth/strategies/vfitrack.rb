module OmniAuth
  module Strategies
    class Vfitrack < OmniAuth::Strategies::OAuth2
      option :client_id, ENV.fetch("VFI_OAUTH_CLIENT_ID", nil)
      option :client_secret, ENV.fetch("VFI_OAUTH_CLIENT_SECRET", nil)
      option :client_options,
             { site: ENV.fetch("VFI_OAUTH_URL", nil),
               connection_opts: { request: { timeout: 120 } } }

      option :authorize_options, { scope: "read" }

      uid { raw_info["userid"] }

      info do
        {
          username: raw_info["username"],
          # and anything else you want to return to your API consumers
        }
      end

      extra do
        {
          "raw_info" => raw_info,
        }
      end

      def raw_info
        @raw_info ||= access_token.response.parsed
      end

      def callback_url
        full_host + script_name + callback_path
      end

      def build_access_token
        verifier = request.params["code"]
        headers = { "X-Requestor" => ENV.fetch("AKAMAI_HEADER_KEY", nil) }

        if Rails.env.development?
          opts = { site: "http://vfi-track-local:3000" }
          local_client = ::OAuth2::Client.new(options.client_id, options.client_secret,
                                              deep_symbolize(opts))
          local_client.auth_code.get_token(
            verifier,
            { redirect_uri: callback_url }
            .merge(token_params.to_hash(symbolize_keys: true))
            .merge(headers: headers),
            deep_symbolize(options.auth_token_params),
          )
        else
          client.auth_code.get_token(
            verifier,
            { redirect_uri: callback_url }
            .merge(token_params.to_hash(symbolize_keys: true))
            .merge(headers: headers),
            deep_symbolize(options.auth_token_params),
          )
        end
      end
    end
  end
end
