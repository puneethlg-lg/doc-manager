require "mini_magick"
require "pathname"
require "fileutils"

module OcrProcessing
  # Converts specific PDF pages into image files using the RMagick gem.
  class ImageConverter
    attr_reader :temp_dir

    # Default settings for image conversion
    DEFAULT_DENSITY = 300 # Dots per inch (resolution)
    DEFAULT_QUALITY = 95  # Image quality percentage
    DEFAULT_FORMAT = "png" # Output image format

    # Initializes the image converter.
    def initialize(temp_dir:)
      @temp_dir = Pathname.new(temp_dir)
      FileUtils.mkdir_p(@temp_dir) unless @temp_dir.directory?
    end

    # Converts a single page of a PDF into an image file in the temp directory.
    def pdf_page_to_image(pdf_path,
                          page_number,
                          output_basename:,
                          density: DEFAULT_DENSITY,
                          quality: DEFAULT_QUALITY,
                          format: DEFAULT_FORMAT)
      pdf_pathname = Pathname.new(pdf_path)
      raise("MiniMagick: PDF file not found: #{pdf_path}") unless pdf_pathname.exist?

      unless page_number.is_a?(Integer) && page_number.positive?
        raise("MiniMagick: Invalid page number '#{page_number}'. Must be a positive integer.")
      end

      # ImageMagick/MiniMagick uses 0-based index for pages
      page_index = page_number - 1

      # Construct the output path
      output_filename = "#{output_basename}_page_#{page_number}.#{format}"
      output_path = @temp_dir.join(output_filename)

      begin
        input_pdf_page = "#{pdf_path}[#{page_index}]"

        # Use the MiniMagick command builder
        convert = MiniMagick::Tool::Convert.new
        convert.density(density) # Set DPI before reading the PDF page
        # Flatten transparency, useful for OCR
        convert.background("white")
        convert.alpha("remove")
        convert.alpha("off")
        convert << input_pdf_page # Input PDF page
        convert.quality(quality) # Set quality after input? (usually before output)
        convert << output_path.to_s # Output path
        convert.call # Execute the command

        # Verify that the output file was actually created
        unless output_path.exist?
          raise("MiniMagick: Conversion command ran, but output file '#{output_path}' was" \
                "not created. Check page number or ImageMagick errors.")
        end

        output_path.to_s # Return the path to the created image
      rescue StandardError => e
        FileUtils.rm_f(output_path.to_s)
        raise("MiniMagick: Unexpected error during single page" \
              "conversion for page #{page_number}: #{e.message}")
      end
    end
  end
end
