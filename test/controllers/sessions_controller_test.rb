require "test_helper"

class SessionsControllerTest < ActionDispatch::IntegrationTest
  setup do
    @org = orgs(:one)
    @user = users(:one)
  end

  test "get new session success" do
    get login_url
    assert_response :success
  end

  test "new renders the new view" do
    get login_url
    assert_select "form > button", "Login with VFI Track"
  end

  test "creating a new session" do
    OmniAuth.config.test_mode = true
    OmniAuth.config.add_mock(:vfitrack, self.class.fake_omniauth_data(@user))
    Rails.application.env_config["omniauth.auth"] = OmniAuth.config.mock_auth[:vfitrack]

    get vfitrack_login_url
    assert_redirected_to org_docs_path(@user.default_org)
  end
end
