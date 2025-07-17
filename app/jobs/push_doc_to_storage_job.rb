class PushDocToStorageJob < ApplicationJob
  include Services::AzureService

  queue_as :critical

  INSYNC_CONTAINER_NAME = "insync".freeze

  def perform(doc_id)
    doc = Doc.find_by(id: doc_id)
    return unless doc&.has_pdf?

    doc.initiate_to_cmus!
    upload_file doc
  end

  private

  def upload_file(doc)
    pdf = doc.pdf_file
    return unless pdf

    sent_file_name = modified_file_name(doc)

    service = create_azure_blob_client(INSYNC_CONTAINER_NAME)
    blob_folder = "US Entry Documents/Entry Packet"
    blob_path = "#{blob_folder}/#{sent_file_name}"

    begin
      if service.create_block_blob(blob_path, pdf.download)
        doc.record_event!(:file_sent_to_cmus, actor: User.system, record: doc,
                                              extra: { sent_file_name: sent_file_name })
        doc.mark_sent_to_cmus!
        logger.info("Upload successful - Blob: #{blob_path}")
      else
        logger.error("Upload failed - Blob: #{blob_path}")
        doc.cmus_upload_failed!
      end
    rescue Faraday::Error => e
      logger.error("Upload error: #{e.message}")
      logger.error(e.backtrace.join("\n"))
    end
  end

  def modified_file_name(doc)
    "#{doc.broker_reference}-#{doc.customer_number}.#{Time.now.to_i}.pdf"
  end
end
