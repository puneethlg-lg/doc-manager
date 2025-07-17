class AdminConstraint
  def self.matches?(request)
    user_id = request.session[:current_user_id]
    return false unless user_id

    user = User.find_by(id: user_id)
    user&.admin?
  end
end
