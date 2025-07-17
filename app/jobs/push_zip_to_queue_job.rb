class PushZipToQueueJob < ApplicationJob
  include Services::AzureService

  queue_as :critical

  QUEUE_NAME = "stitch-request".freeze
  ZIP_CONTAINER_NAME = "doc-manager".freeze
  TARGET_QUEUE = "zip-stitch-response".freeze

  def perform(doc_id)
    # Push the zip file to the queue
    doc = Doc.find(doc_id)
    return unless doc&.only_zip_file_uploaded?

    begin
      blob_path = upload_zip_file(doc)
      return unless blob_path

      send_stitch_request(doc, blob_path)
      send_doc_status(doc, true)
      doc.record_pdf_processing("PDF stitching request sent successfully")
    rescue StandardError => e
      logger.error e.backtrace.join("\n")
      send_doc_status(doc, false)
      doc.record_pdf_processing("PDF stitching failed at sending request")
    end
  end

  private

  def upload_zip_file(doc)
    zip_file = doc.zip_file
    return unless zip_file

    sent_file_name = zip_file.filename.to_s
    blob_path = "original_zips/#{doc.id}-#{sent_file_name}"
    blob_client = create_azure_blob_client(ZIP_CONTAINER_NAME)
    if blob_client.create_block_blob(blob_path, zip_file.download)
      logger.info("Upload successful - Blob: #{blob_path} for doc_id=#{doc.id}")
    else
      logger.error("Upload failed - Blob: #{blob_path} for doc_id=#{doc.id}")
      blob_path = nil
      send_doc_status(doc, false)
      doc.record_pdf_processing("PDF stitching failed at uploading")
    end
    blob_path
  end

  def send_stitch_request(doc, blob_path)
    file_name_prefix = File.basename(blob_path, File.extname(blob_path))
    source_zip_file = "/#{ZIP_CONTAINER_NAME}/#{blob_path}"
    stitch_request = { "stitch_request" => {} }
    source_files = [{ "path" => source_zip_file }]
    stitch_request["stitch_request"]["source_files"] = source_files
    stitch_request["stitch_request"]["reference_info"] =
      { "doc_id" => doc.id, "zip_file_path" => source_zip_file, "timestamp" => Time.now.utc.to_i }
    stitch_request["stitch_request"]["destination_file"] =
      { "path" => "/#{ZIP_CONTAINER_NAME}/stitched_pdfs/#{file_name_prefix}.pdf" }
    stitch_request["stitch_request"]["target_queue"] = TARGET_QUEUE

    queue_client = create_azure_queue_client
    queue_message = stitch_request.to_json
    queue_client.create_message(QUEUE_NAME, queue_message)
    logger.info("Stitch request sent to queue '#{QUEUE_NAME}' for" \
                "doc_id=#{doc.id} with message: #{queue_message}")
  end

  def send_doc_status(doc, success)
    if success
      doc.send_to_stitcher!
    else
      doc.stitch_failed!
    end
  end
end
