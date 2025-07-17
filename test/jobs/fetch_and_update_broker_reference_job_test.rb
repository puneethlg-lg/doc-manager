require "test_helper"

class FetchAndUpdateBrokerReferenceJobTest < ActiveJob::TestCase
  test "updates doc with broker reference if exactly one is found" do
    customer = Customer.create!(customer_number: "CUST456")

    doc = docs(:one)
    doc.uploaded_files.attach(active_storage_blobs(:first_upload_blob))
    doc.update!(bl_number: "BL123", customer: customer, broker_reference: nil,
                status: "no_broker_ref")

    VfiTrack::BrokerReferenceFetcher.stub :find_broker_references, ["BR999"] do
      VfiTrack::BrokerReferenceValidator.stub :valid?, true do
        FetchAndUpdateBrokerReferenceJob.perform_now(doc.id)
      end
    end
    doc.reload
    assert_equal "BR999", doc.broker_reference
  end

  test "does not update if no broker references are found" do
    customer = Customer.create!(customer_number: "CUST456")

    doc = docs(:one)
    doc.update!(bl_number: "BL123", customer: customer, broker_reference: nil)

    VfiTrack::BrokerReferenceFetcher.stub :find_broker_references, [] do
      Rails.logger.stub :info, nil do
        FetchAndUpdateBrokerReferenceJob.perform_now(doc.id)
      end
    end

    assert_nil doc.reload.broker_reference
  end

  test "does not update if multiple broker references are found" do
    customer = Customer.create!(customer_number: "CUST456")

    doc = docs(:one)
    doc.update!(bl_number: "BL123", customer: customer, broker_reference: nil)

    Rails.logger.stub :warn, lambda { |msg|
      assert_match(/Multiple broker references found/, msg)
    } do
      VfiTrack::BrokerReferenceFetcher.stub :find_broker_references, %w[BR1 BR2] do
        FetchAndUpdateBrokerReferenceJob.perform_now(doc.id)
      end
    end

    assert_nil doc.reload.broker_reference
  end

  test "does nothing if doc not found" do
    assert_nothing_raised do
      FetchAndUpdateBrokerReferenceJob.perform_now(-1)
    end
  end

  test "does nothing if doc already has broker reference" do
    customer = Customer.create!(customer_number: "CUST456")

    doc = docs(:one)
    doc.bl_number = "BL123"
    doc.customer = customer

    # Stub the validator so we can set any broker reference
    VfiTrack::BrokerReferenceValidator.stub :valid?, true do
      doc.broker_reference = "BR999"
      doc.save!
    end

    # Ensure the job doesn't update it again
    VfiTrack::BrokerReferenceFetcher.stub :find_broker_references, ["NEW_REF"] do
      FetchAndUpdateBrokerReferenceJob.perform_now(doc.id)
    end

    # Still the original value, not updated
    assert_equal "BR999", doc.reload.broker_reference
  end

  test "logs error if job raises exception" do
    customer = Customer.create!(customer_number: "CUST456")

    doc = docs(:one)
    doc.update!(bl_number: "BL123", customer: customer, broker_reference: nil)

    Rails.logger.stub :error, lambda { |msg|
      assert_match(%r{Failed to fetch/update broker_reference for Doc #{doc.id}: unexpected}, msg)
    } do
      VfiTrack::BrokerReferenceFetcher.stub :find_broker_references, ->(*) { raise "unexpected" } do
        FetchAndUpdateBrokerReferenceJob.perform_now(doc.id)
      end
    end
  end
end
