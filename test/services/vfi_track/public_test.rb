require "test_helper"

class VfiTrack::PublicTest < ActiveSupport::TestCase
  def setup
    @service = VfiTrack::Public.instance
  end

  test "get sends correct request with query params" do
    mock_response = Minitest::Mock.new
    mock_response.expect(:body, { "exists" => true })

    mock_connection = Minitest::Mock.new
    mock_connection.expect(:get, mock_response,
                           ["/entries/exists", { customer_number: "foo", broker_reference: "bar" }])

    @service.stub :connection, mock_connection do
      response = @service.get("/entries/exists",
                              query: { customer_number: "foo", broker_reference: "bar" })
      assert_equal({ "exists" => true }, response.body)
    end

    mock_connection.verify
    mock_response.verify
  end
end
