require_relative "ocr_test_helper"

class TesseractProcessorTest < ActiveSupport::TestCase
  expected_txt_result = 'This is an example of an “Image-based PDF” (also known as image-only PDFs).

Image-based PDFs are typically created through scanning paper in a copier, taking photographs
or taking screenshots. To a computer, they are images. Though we humans can see text in the
image, the file only consists of the image layer but not the searchable text layer that True PDFs
contain. As a result, we cannot use a computer to search the text we see in the image as that text
layer is missing. There are times when discovery is produced, it will be in an image-based PDF
format. When you come across image-based PDFs, ask the U.S. Attorney’s Office in what
format was that file originally. Second, ask if they have it in a searchable format and specifically
if they have it in a digitally created, True, Text-based PDF format. They may not, as they often
receive PDFs from other sources before they provide them to you, but you will want to know
what is the format in which they have it in, and what is the original format of the file (as far as
they know).'.freeze

  def setup
    # Assuming Tesseract is installed in the test environment
    @processor = OcrProcessing::TesseractProcessor.new
    @image_path = fixture_path("ocr-text-image.png") # Image with text
    @blank_image_path = fixture_path("ocr-blank.png") # Image without text
  end

  test "initialize should check tesseract availability" do
    # Implicitly tested by setup, assuming tesseract is available
    assert_nothing_raised do
      OcrProcessing::TesseractProcessor.new
    end
    # NOTE: Testing the negative case (tesseract not installed) is harder
    # without modifying the PATH or mocking system calls.
  end

  test "process_image should extract text from a valid image" do
    # This test depends heavily on the content of ocr-text-image.png
    extracted_text = @processor.process_image(@image_path)

    assert_not_nil extracted_text
    assert extracted_text.include?(expected_txt_result),
           "Extracted text '#{extracted_text}' did not contain '#{expected_txt_result}'"
  end

  test "process_image should return empty string for a blank image" do
    extracted_text = @processor.process_image(@blank_image_path)
    assert_equal "", extracted_text.strip
  end

  test "process_image should raise error for non-existent image path" do
    # RTesseract.new raises an error if the file doesn"t exist
    assert_raises(RTesseract::Error, /Input file not found/) do
      @processor.process_image("non_existent_image.png")
    end
  end
end
