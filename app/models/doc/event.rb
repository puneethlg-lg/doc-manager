class Doc::Event < ApplicationRecord
  belongs_to :doc

  belongs_to :actor, class_name: "User"
  belongs_to :record, polymorphic: true

  store_accessor :extra, :sent_file_name, :broker_references

  SENT_FILE_NAME = "sent_file_name".freeze
  PDF_PROCESSING_RESPONSE = "pdf_processing_response".freeze
  OCR_PROCESSING_RESPONSE = "ocr_processing_response".freeze
  BROKER_REFERENCES = "broker_references".freeze

  SUPPORTED_ACTIONS = %w[
    file_created
    file_updated
    file_renamed
    folder_created
    metadata_updated
    ocr_processed
    pdf_processing
    fetching_broker_reference
    broker_reference_auto_filled
    broker_reference_not_unique
    broker_reference_fetch_completed
    file_sent_to_cmus
  ].freeze

  validates :action, inclusion: {
    in: SUPPORTED_ACTIONS,
    message: "%<value>s is not a valid action",
  }

  def additional_info
    info = ""

    info += "File name: #{extra[SENT_FILE_NAME]}" if extra.key?(SENT_FILE_NAME)
    info += extra[OCR_PROCESSING_RESPONSE] if extra.key?(OCR_PROCESSING_RESPONSE)
    info += extra[PDF_PROCESSING_RESPONSE] if extra.key?(PDF_PROCESSING_RESPONSE)
    info += extra[BROKER_REFERENCES].join(", ") if extra.key?(BROKER_REFERENCES)

    info
  end
end
