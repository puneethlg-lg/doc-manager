require "test_helper"

class VfitrackTest < ActiveSupport::TestCase
  # Setup and teardown are actually hooks that get called by minitest
  def setup
    OmniAuth.config.test_mode = true
  end

  def teardown
    OmniAuth.config.test_mode = false
  end

  def strategy(options = {})
    OmniAuth::Strategies::Vfitrack.new(Rails.application.app, options)
  end

  def fake_raw_info
    { "access_token" => "b82WNlKSo2TNbDjeiJcgSj5y9woNiv2_yVSycMMeAk8",
      "token_type" => "Bearer",
      "expires_in" => 7199,
      "scope" => "read",
      "created_at" => 1_738_010_719,
      "username" => "testuser",
      "userid" => 4 }
  end

  test "accessing the user id" do
    subject = strategy
    subject.stub(:raw_info, fake_raw_info) do
      assert_equal fake_raw_info["userid"], subject.uid
    end
  end

  test "accessing the username" do
    subject = strategy
    subject.stub(:raw_info, fake_raw_info) do
      assert_equal fake_raw_info["username"], subject.info[:username]
    end
  end

  test "strategy name is vfitrack" do
    assert_equal "vfitrack", strategy.options.name
  end

  test "client id is set from env" do
    assert_equal ENV.fetch("VFI_OAUTH_CLIENT_ID", nil), strategy.options.client_id
  end

  test "client secret is set from env" do
    assert_equal ENV.fetch("VFI_OAUTH_CLIENT_SECRET", nil), strategy.options.client_secret
  end

  test "VFI Track url is set from env" do
    assert_equal ENV.fetch("VFI_OAUTH_URL", nil), strategy.options["client_options"]["site"]
  end
end
