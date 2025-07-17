class SyncPdfStitcherQueueMessagesJob
  include Sidekiq::Job
  include Services::AzureService

  QUEUE_NAME = "zip-stitch-response".freeze

  # How often to re-enqueue this job if the queue was empty or processing is done
  DEFAULT_POLL_INTERVAL = 60 # seconds
  # How many messages to fetch in one go
  DEFAULT_MESSAGES_TO_PEEK = 10

  def perform
    queue_client = create_azure_queue_client
    messages = queue_client.list_messages(QUEUE_NAME, DEFAULT_POLL_INTERVAL,
                                          { number_of_messages: DEFAULT_MESSAGES_TO_PEEK })

    if messages.any?
      messages.each_with_index do |message, index|
        logger.debug "  Message #{index + 1} Text: #{message.message_text.inspect}"

        message_content = JSON.parse(message.message_text)
        if process_queue_message(message_content)
          queue_client.delete_message(QUEUE_NAME, message.id,
                                      message.pop_receipt)
        end
      end
    end
  rescue StandardError => e
    logger.error "Azure Queue Poller: Error polling " \
                 "queue - #{QUEUE_NAME}: #{e.class} - #{e.message}"
    logger.error e.backtrace.join("\n")
  end

  def process_queue_message(message_content)
    logger.debug "Processing message: #{message_content}"
    stitch_response = message_content["stitch_response"]
    doc_id = stitch_response["reference_info"]["doc_id"]
    doc = Doc.find(doc_id)
    unless doc
      logger.error "Doc with ID #{doc_id} not found. Skipping processing."
      return true
    end
    if stitch_response["errors"]
      logger.error "Stitch response for Doc ID #{doc_id} " \
                   "contains errors: #{stitch_response['errors']}"
      doc.stitch_failed!
      doc.record_pdf_processing("PDF stitching failed with errors")
      return true
    end
    download_doc?(doc, stitch_response)
  end

  def download_doc?(doc, stitch_response)
    container, file_path = parse_file_path(stitch_response["destination_file"]["path"])
    blob_client = create_azure_blob_client(container)
    file_name = File.basename(file_path)
    doc_id_prefix = "#{doc.id}-"
    file_name = file_name[doc_id_prefix.length..] if file_name.start_with?(doc_id_prefix)
    blob = blob_client.get_blob(file_path)
    if blob
      doc.uploaded_files.attach(io: StringIO.new(blob), filename: file_name,
                                content_type: "application/pdf")
      doc.stitch_success!
      doc.record_pdf_processing("PDF stitched successfully")
      logger.info("Download successful - Blob: #{file_path}")

      delete_blobs(stitch_response)
      doc.process_ocr
      true
    else
      logger.error("Download failed - Blob not found: #{file_path}")
      doc.stitch_failed!
      doc.record_pdf_processing("PDF stitching failed at downloading")
      false
    end
  end

  def delete_blobs(stitch_response)
    container, file_path = parse_file_path(stitch_response["destination_file"]["path"])
    blob_client = create_azure_blob_client(container)
    blob_client.delete_blob(file_path)

    container2, file_path2 = parse_file_path(stitch_response["reference_info"]["zip_file_path"])
    blob_client2 = create_azure_blob_client(container2)
    blob_client2.delete_blob(file_path2)
  rescue StandardError => e
    logger.error "Error deleting blobs after pdf stitching: #{e.message}"
  end

  def parse_file_path(path)
    container, *file_path = Pathname.new(path).each_filename.to_a
    [container, file_path.join("/")]
  end
end
