class SessionsController < ApplicationController
  def new
    render :new
  end

  def create
    auth = request.env["omniauth.auth"]
    info = auth["info"]

    user = user(info)

    # TODO: handle this better
    raise  "Invalid User" unless user

    reset_session
    session[:current_user_id] = user.id
    redirect_to org_docs_path(user.default_org)
  end

  def logout
    reset_session
    redirect_to root_path
  end

  private

  def user(info)
    User.find_by_name(info["username"])
  end
end
