module ApiAuthenticatable
  extend ActiveSupport::Concern

  class_methods do
    def api_authenticate(actions:)
      skip_before_action :check_authentication, only: actions
      protect_from_forgery with: :null_session, only: actions
      prepend_before_action :authenticate_api_request, only: actions
    end
  end

  private

  def authenticate_api_request
    user = if logged_in?
             current_user
           elsif (api_key = request.headers["X-API-Key"]).present?
             User.find_by(api_key: api_key)
           end

    if user
      session[:current_user_id] = user.id
    else
      render json: { error: "Unauthorized" }, status: :unauthorized
    end
  end
end
