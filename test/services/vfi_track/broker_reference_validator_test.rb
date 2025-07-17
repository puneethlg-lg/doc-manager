require "test_helper"
require "webmock/minitest"

class VfiTrack::BrokerReferenceValidatorTest < ActiveSupport::TestCase
  def setup
    @customer_number = "12345"
    @broker_reference = "BR6789"
    @url = "#{ENV.fetch('VFI_OAUTH_URL', 'http://localhost:3000')}/api/v1/entries/exists"
  end

  test "returns true when external service confirms existence" do
    stub_request(:get, @url)
      .with(
        query: {
          customer_number: @customer_number,
          broker_reference: @broker_reference,
        },
        headers: {
          "Authorization" => "Token token=integration:#{ENV.fetch('VFI_TRACK_API_TOKEN', 'token')}",
          "Content-Type" => "application/json",
          "Accept" => "application/json",
        },
      )
      .to_return(
        status: 200,
        body: { exists: true }.to_json,
        headers: { "Content-Type" => "application/json" },
      )

    assert_equal true,
                 VfiTrack::BrokerReferenceValidator.valid?(@customer_number, @broker_reference)
  end

  test "returns false when external service says record does not exist" do
    stub_request(:get, @url)
      .with(query: { customer_number: @customer_number, broker_reference: @broker_reference })
      .to_return(status: 200, body: { exists: false }.to_json,
                 headers: { "Content-Type" => "application/json" })

    assert_equal false,
                 VfiTrack::BrokerReferenceValidator.valid?(@customer_number, @broker_reference)
  end

  test "returns false when response is missing 'exists' key" do
    stub_request(:get, @url)
      .with(query: { customer_number: @customer_number, broker_reference: @broker_reference })
      .to_return(status: 200, body: { some_key: true }.to_json,
                 headers: { "Content-Type" => "application/json" })

    assert_equal false,
                 VfiTrack::BrokerReferenceValidator.valid?(@customer_number, @broker_reference)
  end

  test "returns false and logs error on 400 response" do
    stub_request(:get, @url)
      .with(query: { customer_number: @customer_number, broker_reference: @broker_reference })
      .to_return(status: 400, body: { error: "Missing parameters" }.to_json,
                 headers: { "Content-Type" => "application/json" })

    Rails.logger.stub :info, nil do
      assert_equal false,
                   VfiTrack::BrokerReferenceValidator.valid?(@customer_number, @broker_reference)
    end
  end

  test "returns false and logs error on 500 response" do
    stub_request(:get, @url)
      .with(query: { customer_number: @customer_number, broker_reference: @broker_reference })
      .to_return(status: 500, body: { error: "Internal Server Error" }.to_json,
                 headers: { "Content-Type" => "application/json" })

    Rails.logger.stub :info, nil do
      assert_equal false,
                   VfiTrack::BrokerReferenceValidator.valid?(@customer_number, @broker_reference)
    end
  end

  test "returns false on connection timeout" do
    stub_request(:get, @url)
      .with(query: { customer_number: @customer_number, broker_reference: @broker_reference })
      .to_timeout

    Rails.logger.stub :error, nil do
      assert_equal false,
                   VfiTrack::BrokerReferenceValidator.valid?(@customer_number, @broker_reference)
    end
  end

  test "returns false on Faraday::ConnectionFailed" do
    connection_mock = Minitest::Mock.new
    connection_mock.expect :get, nil do
      raise Faraday::ConnectionFailed, "unreachable"
    end

    VfiTrack::Public.instance.stub :connection, connection_mock do
      Rails.logger.stub :error, nil do
        assert_equal false,
                     VfiTrack::BrokerReferenceValidator.valid?(@customer_number, @broker_reference)
      end
    end
  end

  test "returns false on Faraday::ParsingError" do
    VfiTrack::Public.instance.stub :get, lambda { |*|
      raise Faraday::ParsingError, "invalid JSON"
    } do
      Rails.logger.stub :error, nil do
        assert_equal false,
                     VfiTrack::BrokerReferenceValidator.valid?(@customer_number, @broker_reference)
      end
    end
  end

  test "returns false when broker_reference is nil" do
    stub_request(:get, @url)
      .with(query: { customer_number: @customer_number, broker_reference: nil })
      .to_return(status: 400, body: { error: "Missing parameters" }.to_json,
                 headers: { "Content-Type" => "application/json" })

    Rails.logger.stub :info, nil do
      assert_equal false, VfiTrack::BrokerReferenceValidator.valid?(@customer_number, nil)
    end
  end

  test "returns false when customer_number is nil" do
    stub_request(:get, @url)
      .with(query: { customer_number: nil, broker_reference: @broker_reference })
      .to_return(status: 400, body: { error: "Missing parameters" }.to_json,
                 headers: { "Content-Type" => "application/json" })

    Rails.logger.stub :info, nil do
      assert_equal false, VfiTrack::BrokerReferenceValidator.valid?(nil, @broker_reference)
    end
  end
end
