class ApplicationController < ActionController::Base
  allow_browser versions: :modern
  before_action :check_authentication
  before_action :set_nav_context

  helper_method :logged_in?, :system_user, :admin_user?

  def check_authentication
    return if guest_access_allowed?

    unless logged_in?
      flash[:error] = "You must be logged in to access this section"
      redirect_to login_url and return
    end

    redirect_to org_docs_path(current_user.default_org) if request.path == root_path
  end

  def logged_in?
    current_user_id.present?
  end

  def admin_user?
    current_user&.admin?
  end

  private

  def current_user
    User.find(current_user_id)
  end

  def current_user_id
    session[:current_user_id]
  end

  def set_nav_context
    @context = Services::DocNavContext.new(params, session, request)
  end

  def guest_access_allowed?
    !logged_in? && %w[new create].include?(action_name) && controller_path.eql?("sessions")
  end

  def system_user
    @system_user ||= User.system
  end

  def ensure_admin_user
    return if admin_user?

    flash[:error] = "You are not authorized to perform this action."
    redirect_to root_path
  end
end
