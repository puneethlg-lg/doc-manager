require "test_helper"

class HomeControllerTest < ActionDispatch::IntegrationTest
  setup do
    @org = orgs(:one)
    @user = users(:one)
    sign_in(@user)
  end

  test "should get about" do
    get home_about_url
    assert_response :success
  end

  test "should display user name" do
    get vfitrack_login_url
    follow_redirect!
    assert_select "a", "Home"
  end
end
