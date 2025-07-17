require_relative "ocr_test_helper"

class OcrProcessorTest < ActiveSupport::TestCase
  def setup
    @temp_dir = create_temp_dir
    @processor = OcrProcessing::OcrProcessor.new(temp_dir: @temp_dir)
    @text_pdf_path = fixture_path("ocr-text.pdf")
    @image_pdf_path = fixture_path("ocr-image.pdf")
    @merged_pdf_path = fixture_path("ocr-merged.pdf")
  end

  def teardown
    teardown_temp_dir(@temp_dir)
  end

  test "process_pdf should use pdf-reader for text-only pdf" do
    mock_page = mock("pdf_page")
    mock_page.expects(:text).returns("Text from page 1").once # Expect .text to be called
    mock_reader = mock("pdf_reader")
    mock_reader.expects(:pages).returns([mock_page]).once
    PDF::Reader.expects(:new).with(@text_pdf_path).returns(mock_reader).once

    # Ensure image conversion/OCR are NOT called
    OcrProcessing::ImageConverter.any_instance.expects(:pdf_page_to_image).never
    OcrProcessing::TesseractProcessor.any_instance.expects(:process_image).never

    result, ocr_processing_response = @processor.process_pdf(@text_pdf_path)

    assert_match "--- Page 1 ---", result
    assert_match "Text from page 1", result

    assert_equal ocr_processing_response, "All pages processed successfully"
  end

  test "process_pdf should use OCR fallback for image-only pdf" do
    # Mock pdf-reader behavior
    mock_page = mock("pdf_page")
    mock_page.expects(:text).returns("").once # Return blank text
    mock_reader = mock("pdf_reader")
    mock_reader.expects(:pages).returns([mock_page]).once
    PDF::Reader.expects(:new).with(@image_pdf_path).returns(mock_reader).once

    # Mock ImageConverter behavior
    fake_image_path = File.join(@temp_dir, "fake_image_page_1.png")
    mock_converter = mock("image_converter")
    # Expect pdf_page_to_image to be called for page 1
    mock_converter.expects(:pdf_page_to_image)
                  .with(@image_pdf_path, 1, output_basename: File.basename(@image_pdf_path, ".pdf"))
                  .returns(fake_image_path).once
    # Stub the initializer to return our mock
    OcrProcessing::ImageConverter.expects(:new).with(temp_dir: @temp_dir).returns(mock_converter)

    # Mock TesseractProcessor behavior
    mock_ocr = mock("tesseract_processor")
    mock_ocr.expects(:process_image).with(fake_image_path).returns("OCR text for page 1").once
    # Stub the initializer to return our mock
    OcrProcessing::TesseractProcessor.expects(:new).returns(mock_ocr)

    # Execute
    result, ocr_processing_response = @processor.process_pdf(@image_pdf_path)

    # Assertions
    assert_match "--- Page 1 ---", result
    assert_match "OCR text for page 1", result

    assert_equal ocr_processing_response, "All pages processed successfully"

    # Ensure fake image file doesn't actually exist (was just a mock return value)
    refute File.exist?(fake_image_path), "Mock should not create real file"
  end

  test "process_pdf should handle errors during page processing gracefully" do
    mock_page = mock("pdf_page")
    mock_page.expects(:text).raises(StandardError, "Simulated page error").once
    mock_reader = mock("pdf_reader")
    mock_reader.expects(:pages).returns([mock_page]).once
    PDF::Reader.expects(:new).with(@text_pdf_path).returns(mock_reader).once

    result, ocr_processing_response = @processor.process_pdf(@text_pdf_path)

    assert_match "--- Page 1 (Error extracting text) , Error: Simulated page error ---", result
    assert_equal ocr_processing_response, "Pages Failed to process: 1"
  end

  test "process_pdf should raise error for malformed PDF" do
    PDF::Reader.expects(:new).with(@text_pdf_path).raises(PDF::Reader::MalformedPDFError,
                                                          "Bad PDF").once

    exception = assert_raises(RuntimeError) do
      @processor.process_pdf(@text_pdf_path)
    end
    assert_match "Failed to read PDF (Malformed):", exception.message
  end

  test "process_pdf should raise error for encrypted PDF" do
    PDF::Reader.expects(:new).with(@text_pdf_path).raises(PDF::Reader::EncryptedPDFError,
                                                          "Locked PDF").once

    exception = assert_raises(RuntimeError) do
      @processor.process_pdf(@text_pdf_path)
    end
    assert_match "Failed to read PDF (Encrypted):", exception.message
  end
end
