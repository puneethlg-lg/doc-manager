require "application_system_test_case"

class OrgDocsTest < ApplicationSystemTestCase
  setup do
    # Set up a test user with access to the org
    @user = users(:admin)
    @org = orgs(:one)

    @pdf = docs(:pdf)
    @pdf.uploaded_files.attach(active_storage_blobs(:first_pdf_blob))
    @pdf.save!

    @zip = docs(:zip)
    @zip.uploaded_files.attach(active_storage_blobs(:first_archive_zip_blob))
    @zip.save!

    @both = docs(:both)
    @both.uploaded_files.attach(active_storage_blobs(:second_archive_zip_blob))
    @both.uploaded_files.attach(active_storage_blobs(:second_pdf_blob))
    @both.save!
    # Log in the user first
    mock_oauth_login(@user)
  end

  test "visiting the org docs index" do
    visit org_docs_path(@org)

    # Assert table headers
    within "table#docs thead tr" do
      assert_text "Selected"
      assert_text "Filename"
      assert_text "Status"
      assert_text "BL Number"
      assert_text "Container number"
      assert_text "Customer number"
      assert_text "Broker Reference"
      assert_text "Owner"
      assert_text "Last Modified"
      assert_text "Actions"
    end

    # Assert each row's data
    within "table#docs tbody" do
      rows = all("tr")
      assert_equal 3, rows.size

      within rows[0] do
        assert_text "archive2.zip"
        assert_text "second.pdf"
        # TODO: Add more assertions as needed for other columns and links
      end

      within rows[1] do
        assert_text "archive.zip"
        # TODO: Add more assertions as needed for other columns and links
      end

      within rows[2] do
        assert_text "first.pdf"
        # TODO: Add more assertions as needed for other columns and links
      end
    end
  end
end
