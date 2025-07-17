module ApplicationHelper
  def username
    user_id = session[:current_user_id]
    return "" unless user_id

    user = User.find(user_id)
    return "" unless user

    user.name
  end
end
