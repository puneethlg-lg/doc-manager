require "test_helper"

class AutoUpdateBrokerReferencesJobTest < ActiveJob::TestCase
  include ActiveJob::TestHelper

  setup do
    clear_enqueued_jobs
  end

  context "Eligible: manual_broker_ref_required: false" do
    setup do
      doc = docs(:one).dup
      doc.update!(
        name: "not_hidden.doc",
        broker_reference: nil,
        status: :pending_to_cmus,
      )
      @doc = doc
    end

    should "enqueue FetchAndUpdateBrokerReferenceJob" do
      perform_enqueued_jobs do
        AutoUpdateBrokerReferencesJob.perform_now
      end
      assert_performed_with(job: FetchAndUpdateBrokerReferenceJob, args: [@doc.id])
    end
  end

  context "Ineligible: broker_reference present" do
    setup do
      doc = docs(:one).dup
      doc.update(
        status: :requires_manual_broker_ref,
        broker_reference: "BR123",
      )
    end

    should "not enqueue FetchAndUpdateBrokerReferenceJob" do
      perform_enqueued_jobs do
        AutoUpdateBrokerReferencesJob.perform_now
      end

      assert_enqueued_jobs 0
    end
  end

  context "Ineligible: hidden doc" do
    setup do
      doc = docs(:one).dup
      doc.update(
        status: :requires_manual_broker_ref,
        broker_reference: nil,
        name: ".keep",
      )
    end

    should "not enqueue job for hidden docs" do
      perform_enqueued_jobs do
        AutoUpdateBrokerReferencesJob.perform_now
      end

      assert_enqueued_jobs 0
    end
  end
end
