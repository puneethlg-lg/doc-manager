require "test_helper"

class VfiTrack::BrokerReferenceFetcherTest < ActiveSupport::TestCase
  def setup
    @bl_number = "BL123"
    @customer_number = "CUST456"
    @url = "http://localhost:3000/api/v1/entries/broker_references"
    @query = {
      bl_number: @bl_number,
      customer_number: @customer_number,
    }
  end

  test "returns all broker references when present" do
    stub_request(:get, @url)
      .with(query: @query)
      .to_return(
        status: 200,
        body: { broker_references: %w[BR123 BR456] }.to_json,
        headers: { "Content-Type" => "application/json" },
      )

    result = VfiTrack::BrokerReferenceFetcher.find_broker_references(@bl_number, @customer_number)
    assert_equal %w[BR123 BR456], result
  end

  test "returns empty array when no broker references are found" do
    stub_request(:get, @url)
      .with(query: @query)
      .to_return(
        status: 200,
        body: { broker_references: [] }.to_json,
        headers: { "Content-Type" => "application/json" },
      )

    result = VfiTrack::BrokerReferenceFetcher.find_broker_references(@bl_number, @customer_number)
    assert_equal [], result
  end

  test "returns empty array and logs error when response is unsuccessful" do
    stub_request(:get, @url)
      .with(query: @query)
      .to_return(
        status: 500,
        body: { error: "Internal Server Error" }.to_json,
        headers: { "Content-Type" => "application/json" },
      )

    Rails.logger.stub :error, lambda { |msg|
      assert_match(/Failed to fetch broker references/, msg)
    } do
      result = VfiTrack::BrokerReferenceFetcher.find_broker_references(@bl_number, @customer_number)
      assert_equal [], result
    end
  end

  test "returns empty array and logs exception on error" do
    VfiTrack::Public.instance.stub :get, ->(*) { raise StandardError, "boom" } do
      Rails.logger.stub :error, lambda { |msg|
        assert_match(/Error fetching broker references: boom/, msg)
      } do
        result = VfiTrack::BrokerReferenceFetcher.find_broker_references(@bl_number,
                                                                         @customer_number)
        assert_equal [], result
      end
    end
  end
end
