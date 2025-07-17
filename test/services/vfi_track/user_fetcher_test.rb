require "test_helper"

class VfiTrack::UserFetcherTest < ActiveSupport::TestCase
  def setup
    @email = "user@example.com"
    @url = "http://localhost:3000/api/v1/users/find_by_email"
    @query = { email: @email }
  end

  test "returns user data when found" do
    user_data = { "id" => 123, "username" => "test_user", "email" => @email }
    stub_request(:get, @url)
      .with(query: @query)
      .to_return(
        status: 200,
        body: { "user" => user_data }.to_json,
        headers: { "Content-Type" => "application/json" },
      )

    result = VfiTrack::UserFetcher.find_user_by_email(@email)
    assert_equal user_data, result
  end

  test "returns nil when no user is found" do
    stub_request(:get, @url)
      .with(query: @query)
      .to_return(
        status: 200,
        body: { "user" => nil }.to_json,
        headers: { "Content-Type" => "application/json" },
      )

    result = VfiTrack::UserFetcher.find_user_by_email(@email)
    assert_nil result
  end

  test "returns nil and logs error when response is unsuccessful" do
    stub_request(:get, @url)
      .with(query: @query)
      .to_return(
        status: 500,
        body: { error: "Internal Server Error" }.to_json,
        headers: { "Content-Type" => "application/json" },
      )

    Rails.logger.stub :error, lambda { |msg|
      assert_match(/Failed to fetch user by email/, msg)
    } do
      result = VfiTrack::UserFetcher.find_user_by_email(@email)
      assert_nil result
    end
  end

  test "raises exception when an error occurs" do
    error = StandardError.new("connection error")

    VfiTrack::Public.instance.stub :get, ->(*) { raise error } do
      assert_raises StandardError do
        VfiTrack::UserFetcher.find_user_by_email(@email)
      end
    end
  end
end
