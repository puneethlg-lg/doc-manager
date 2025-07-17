class ProcessDocWithOcrJob < ApplicationJob
  require "ocr_processing/ocr_processor"

  queue_as :low

  def perform(doc_id)
    doc = Doc.find_by(id: doc_id)
    return unless doc&.has_pdf?

    ocr_processing_response = "Not Done"

    begin
      doc.send_to_ocr!
      file_io = doc.pdf_file.download
      file_name = doc.name

      ocr = OcrProcessing::OcrProcessor.new(temp_dir: "tmp_ocr")

      full_text = ""
      Tempfile.open([file_name, ".pdf"]) do |temp_file|
        temp_file.binmode
        temp_file.write(file_io)
        temp_file.rewind

        resp_text, ocr_processing_response = ocr.process_pdf(temp_file.path)

        full_text = resp_text.delete("\x00")
      end

      doc_content = doc.doc_content || doc.build_doc_content
      doc_content.full_content = full_text
      doc.ocr_successful! if doc_content.save!
    rescue StandardError => e
      doc.ocr_failed!
      Rails.logger.error("Error processing PDF with OCR: #{file_name}, #{e.message}")
      ocr_processing_response = "Completely Failed"
    end

    doc.record_event!(:ocr_processed, actor: User.system, record: doc,
                                      extra: { ocr_processing_response: ocr_processing_response })
    doc.mark_no_broker_ref! if doc.may_mark_no_broker_ref?
    doc.fetch_broker_references!
  end
end
