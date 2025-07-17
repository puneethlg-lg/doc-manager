require_relative "ocr_test_helper"

class ImageConverterTest < ActiveSupport::TestCase
  def setup
    @temp_dir = create_temp_dir
    @converter = OcrProcessing::ImageConverter.new(temp_dir: @temp_dir)
    @pdf_path = fixture_path("ocr-text.pdf") # Use a simple PDF for conversion tests
    @basename = File.basename(@pdf_path, ".pdf")
  end

  def teardown
    teardown_temp_dir(@temp_dir)
  end

  test "should convert a valid PDF page to an image file" do
    page_num = 1
    image_path = @converter.pdf_page_to_image(
      @pdf_path,
      page_num,
      output_basename: @basename,
      format: "png",
    )

    assert_not_nil image_path, "Should return a path on success"
    assert File.exist?(image_path), "Image file should exist at #{image_path}"
    assert_equal File.join(@temp_dir, "#{@basename}_page_#{page_num}.png"), image_path

    # Basic check if it looks like a PNG
    assert_equal ".png", File.extname(image_path)
    assert File.size(image_path).positive?, "Image file should not be empty"
  end

  test "should raise error if PDF path does not exist" do
    assert_raises(RuntimeError, /MiniMagick: PDF file not found/) do
      @converter.pdf_page_to_image("non_existent_file.pdf", 1, output_basename: "test")
    end
  end

  test "should raise error for invalid page number (zero)" do
    assert_raises(RuntimeError, /MiniMagick: Invalid page number/) do
      @converter.pdf_page_to_image(@pdf_path, 0, output_basename: @basename)
    end
  end

  test "should raise error for invalid page number (negative)" do
    assert_raises(RuntimeError, /MiniMagick: Invalid page number/) do
      @converter.pdf_page_to_image(@pdf_path, -1, output_basename: @basename)
    end
  end

  test "should raise error if page number is out of bounds" do
    # Assumes the underlying convert command fails or produces no output
    assert_raises(RuntimeError,
                  /MiniMagick: Unexpected error during single page conversion|
                  MiniMagick: Conversion command ran, but output file .* was not created/x) do
      @converter.pdf_page_to_image(@pdf_path, 999, output_basename: @basename)
    end
  end

  test "should use specified format" do
    page_num = 1
    image_path = @converter.pdf_page_to_image(
      @pdf_path,
      page_num,
      output_basename: @basename,
      format: "jpg",
    )
    assert_not_nil image_path
    assert File.exist?(image_path)
    assert_equal ".jpg", File.extname(image_path)
  end
end
