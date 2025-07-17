require "simplecov"
SimpleCov.start do
  add_filter "/test/"
end

require "minitest/autorun"
require "active_support/test_case" # Keep this for the test structure
require "fileutils"
require "pathname"
require "minitest/mock"
require "mocha/minitest"

# Define paths relative to this helper file
FIXTURES_PATH = Pathname.new(File.expand_path("../../fixtures", __dir__))
# Use a different temp base
TEMP_DIR_BASE = Pathname.new(File.expand_path("../tmp/test_runs_ocr", __dir__))

# Manually require ONLY the files needed for OCR tests
require_relative "../../../lib/ocr_processing/image_converter"
require_relative "../../../lib/ocr_processing/tesseract_processor"
require_relative "../../../lib/ocr_processing/ocr_processor"

# Ensure temp dir base exists and is clean
FileUtils.rm_rf(TEMP_DIR_BASE)
FileUtils.mkdir_p(TEMP_DIR_BASE)

# Global setup/teardown specific to OCR tests
class ActiveSupport::TestCase
  include Mocha::API
  def create_temp_dir
    Dir.mktmpdir(nil, TEMP_DIR_BASE)
  end

  def teardown_temp_dir(dir)
    FileUtils.remove_entry(dir) if dir && Dir.exist?(dir)
  end

  def fixture_path(filename)
    path = FIXTURES_PATH.join("files", filename)
    raise "Fixture file not found: #{path}" unless path.exist?

    path.to_s
  end
end
