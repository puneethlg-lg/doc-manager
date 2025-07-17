require "test_helper"

class DocNavContextTest < ActiveSupport::TestCase
  def session(user_id = 1)
    { current_user_id: user_id }.with_indifferent_access
  end

  def base_class
    Services::DocNavContext
  end
end
