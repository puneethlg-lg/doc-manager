require "English"
require "rtesseract"
require "pathname"
require "fileutils"

module OcrProcessing
  # Converts specific PDF pages into image files using the RMagick gem.
  class TesseractProcessor
    def initialize
      check_tesseract_availability
    end

    def process_image(image_path)
      # Use RTesseract to process the image file
      # Options:
      # - psm: Page Segmentation Mode (e.g., 3 for auto, 6 for single block of text)
      # - lang: Language(s) (e.g., 'eng', 'eng+fra'). Needs corresponding tessdata files installed.
      ocr_instance = RTesseract.new(image_path, psm: 3, lang: "eng")
      ocr_instance.to_s.strip # Run OCR and get text
    end

    # Basic check if the 'tesseract' command is available.
    def check_tesseract_availability
      # Run `tesseract --version` and capture output (stdout and stderr)
      version_output = `tesseract --version 2>&1`
      exit_status = $CHILD_STATUS # Get the exit status of the last command

      unless exit_status.success? && version_output.include?("tesseract")
        raise "Missing or non-functional dependency: Tesseract OCR"
      end

      # Try to extract version number (adjust regex if needed for different tesseract outputs)
      # Matches "tesseract vX.Y.Z" or "tesseract X.Y.Z"
      version_match = version_output.match(/tesseract\s+v?([\d\.]+)/)
      unless version_match && version_match[1]
        raise "Tesseract command ran, but could not parse version info reliably " \
              "from output: #{version_output.lines.first.strip}"
      end

      version_match[1]

    # Couldn't parse version, but command ran

    # Be strict - raise an error
    rescue Errno::ENOENT
      raise "Missing dependency: Tesseract OCR (not found in PATH)" # Be strict - raise an error
    end
  end
end
