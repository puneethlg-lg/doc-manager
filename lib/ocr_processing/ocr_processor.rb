require "pdf-reader"
require "fileutils"
require_relative "image_converter"

module OcrProcessing
  class OcrProcessor
    attr_reader :temp_dir

    # Initializes the OcrProcessor.
    def initialize(temp_dir:)
      @temp_dir = temp_dir
    end

    # Extracts text from a PDF file.
    def process_pdf(pdf_path)
      full_text = ""

      begin
        reader = PDF::Reader.new(pdf_path)

        converter = OcrProcessing::ImageConverter.new(temp_dir: @temp_dir)
        ocr = OcrProcessing::TesseractProcessor.new
        pdf_basename = File.basename(pdf_path, ".pdf")

        error_pages = []

        reader.pages.each_with_index do |page, index|
          page_text = page.text
          full_text << "--- Page #{index + 1} ---\n"
          if page_text.blank?
            image_path = converter.pdf_page_to_image(pdf_path, index + 1,
                                                     output_basename: pdf_basename)
            page_text = ocr.process_image(image_path)
          end
          full_text << page_text
          full_text << "\n\n" # Add spacing between pages
        rescue StandardError => e
          full_text << "--- Page #{index + 1} (Error extracting text) , Error: #{e.message} ---\n\n"
          error_pages << (index + 1)
        ensure
          FileUtils.rm_f(image_path.to_s)
        end

        processing_response = if error_pages.any?
                                "Pages Failed to process: #{error_pages.join(', ')}"
                              else
                                "All pages processed successfully"
                              end

        [full_text, processing_response]
      rescue PDF::Reader::MalformedPDFError => e
        raise "Failed to read PDF (Malformed): #{pdf_path}, Error: #{e.message}"
      rescue PDF::Reader::EncryptedPDFError => e
        raise "Failed to read PDF (Encrypted): #{pdf_path}, Error: #{e.message}"
      rescue StandardError => e
        raise "Failed to process PDF with OcrProcessor: #{pdf_path}, Error: #{e.message}"
      end
    end
  end
end
