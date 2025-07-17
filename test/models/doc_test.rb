require "test_helper"

class DocTest < ActiveSupport::TestCase
  include ActiveJob::TestHelper

  test "path depths should return the doc path depth" do
    doc = docs(:one)
    name = doc.name
    doc.update!(path: "/this/is/nested")

    res = Doc.where(name: name).with_path_depth.first
    assert_equal 3, res.path_depth
  end

  test "path depths should return the folder depth" do
    doc = docs(:one)
    name = doc.name

    res = Doc.where(name: name).with_depths("/a/folder").first
    assert_equal 2, res.folder_depth
  end

  test "files_in returns only files for the folder" do
    doc1 = docs(:one)
    doc2 = docs(:two)

    doc1.update(path: "/")
    doc2.update(path: "/subfolder")

    assert_not_includes Doc.files_in("/"), doc2
  end

  test "folders_in returns only subfolders for the folder" do
    doc1 = docs(:one)
    doc2 = docs(:two)

    doc1.update(path: "/")
    doc2.update(path: "/subfolder")

    # Folders in uses a group_by to group the folders
    # That means using normal activerecord functions
    # on it can trigger errors
    # Basically, it should only be used to loop through folder names
    results = Doc.folders_in("/").to_a
    assert_equal 1, results.count
    assert_equal "/subfolder", results.first.path
  end

  test "has_pdf? returns true when PDF is attached" do
    doc = docs(:one)
    doc.update(path: "/")
    doc.uploaded_files.attach(active_storage_blobs(:first_upload_blob))
    assert doc.reload.has_pdf? # Reload to ensure attachment is saved
  end

  test "has_pdf? returns false when non-PDF is attached" do
    doc = docs(:one)
    doc.update(path: "/")
    doc.uploaded_files.attach(active_storage_blobs(:second_upload_blob))
    refute doc.reload.has_pdf?
  end

  test "has_pdf? returns false when no files are attached" do
    doc = docs(:one)
    doc.update(path: "/")
    refute doc.has_pdf?
  end

  test "should initiate OCR and enqueue job if PDF is present and OCR not initiated" do
    doc = docs(:one)
    doc.uploaded_files.attach(active_storage_blobs(:first_upload_blob))
    doc.stub :has_pdf?, true do
      assert doc.may_initiate_ocr?

      assert_enqueued_with(job: ProcessDocWithOcrJob, args: [doc.id]) do
        doc.process_ocr
      end

      assert_equal "pending_ocr", doc.status
    end
  end

  test "shouldn't enqueue ProcessDocWithOcrJob if OCR is failed" do
    doc = docs(:one)
    doc.status = "ocr_failed"
    doc.stub :has_pdf?, true do
      assert_equal "ocr_failed", doc.status
      assert_no_enqueued_jobs do
        doc.process_ocr
      end
    end
  end

  test "should NOT enqueue job if OCR was already successful" do
    doc = docs(:one)
    doc.status = "ocr_success"
    doc.stub :has_pdf?, true do
      assert_no_enqueued_jobs do
        doc.process_ocr
      end
    end
  end

  test "should NOT enqueue job if no PDF is present" do
    doc = docs(:one)
    doc.stub :has_pdf?, false do
      assert_no_enqueued_jobs do
        doc.process_ocr
      end
    end
  end

  test "should transition to ocr_success from sent_to_ocr" do
    doc = docs(:one)
    doc.status = "sent_to_ocr"
    assert doc.may_ocr_successful?

    doc.ocr_successful!

    assert_equal "ocr_success", doc.status
  end

  test "should not allow ocr_successful from invalid state" do
    doc = docs(:one)
    doc.status = "created"

    refute doc.may_ocr_successful?

    assert_raises AASM::InvalidTransition do
      doc.ocr_successful!
    end
  end

  test "enqueues PushDocToStorageJob when broker_reference changes and has PDF" do
    doc = docs(:one)

    # Stub the external validator to return true (so validation passes)
    VfiTrack::BrokerReferenceValidator.stub :valid?, true do
      # Stub has_pdf? to return true
      doc.stub :has_pdf?, true do
        assert_enqueued_with(job: PushDocToStorageJob, args: [doc.id]) do
          doc.update!(broker_reference: "BR123")
        end
      end
    end
  end

  test "adds validation error when broker_reference is invalid" do
    doc = docs(:one)

    VfiTrack::BrokerReferenceValidator.stub :valid?, false do
      doc.broker_reference = "invalid"
      refute doc.valid?(:update)
      assert_includes doc.errors[:broker_reference], "is invalid"
    end
  end

  test "returns false when no files are uploaded" do
    doc = docs(:one)
    doc.status = "created"
    assert_not doc.only_zip_file_uploaded?
  end

  test "returns the first pdf file if present" do
    doc = docs(:one)
    # Attach a pdf blob first
    pdf_blob = active_storage_blobs(:first_upload_blob) # should have content_type 'application/pdf'
    doc.uploaded_files.attach(pdf_blob)

    # Reload attachments association so it's up to date
    doc.reload

    # Now pdf_file should return the attached pdf
    pdf_attachment = doc.uploaded_files.find { |file| file.content_type == "application/pdf" }

    assert_equal pdf_attachment, doc.pdf_file
  end

  test "returns nil if no pdf file present" do
    doc = docs(:one)
    # Make sure no pdf attached here
    assert_nil doc.pdf_file # <- use assert_nil instead of assert_equal nil, ...
  end

  test "enqueues FetchAndUpdateBrokerReferenceJob after save" do
    customer = Customer.create!(customer_number: "CUST456")

    doc = docs(:one)
    doc.bl_number = "BL123"
    doc.customer = customer
    doc.broker_reference = nil
    doc.status = "no_broker_ref"
    doc.uploaded_files.attach(active_storage_blobs(:first_upload_blob))
    doc.save

    assert_enqueued_with(
      job: FetchAndUpdateBrokerReferenceJob,
      args: [doc.id],
    )
  end

  test "does NOT enqueue job if broker_reference is already present" do
    customer = Customer.create!(customer_number: "CUST999")

    doc = docs(:one)
    doc.bl_number = "BL999"
    doc.customer = customer
    doc.broker_reference = "EXISTING"
    doc.save

    assert_no_enqueued_jobs
  end

  test "job is enqueued only once per save" do
    customer = Customer.create!(customer_number: "CUSTX")

    doc = docs(:one)
    doc.bl_number = "BLX"
    doc.customer = customer
    doc.broker_reference = nil
    doc.status = "no_broker_ref"
    doc.uploaded_files.attach(active_storage_blobs(:first_upload_blob))
    doc.save

    perform_enqueued_jobs # Clear the job queue

    doc.update!(bl_number: "BLX2")

    assert_enqueued_jobs 1
    assert_enqueued_with(job: FetchAndUpdateBrokerReferenceJob, args: [doc.id])
  end
end
