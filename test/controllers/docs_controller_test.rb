require "test_helper"

class DocsControllerTest < ActionDispatch::IntegrationTest
  setup do
    @doc = docs(:one)
    @org = orgs(:one)
    @user = users(:one)
    @user.update!(api_key: SecureRandom.hex(32))
    sign_in(@user)
  end

  test "should get index" do
    get org_docs_url(@org.id)
    assert_response :success
  end

  test "should validate path query param" do
    get org_docs_url(@org.id, path: "invalid-oh-my")
    assert_response :unprocessable_entity
  end

  # Tests that we link back to /valid
  test "should be folder aware" do
    get org_docs_url(@org.id, path: "/valid/path")
    assert_select "a", href: %r{/valid}
  end

  test "should get new" do
    get new_org_doc_url(@org.id)
    assert_response :success
  end

  test "should show doc" do
    get org_doc_url(@org.id, @doc)
    assert_response :success
  end

  test "should get edit" do
    get edit_org_doc_url(@org.id, @doc)
    assert_response :success
  end

  test "should update doc" do
    patch org_doc_url(@org.id, @doc),
          params: { doc_info: { name: @doc.name, path: "/", bl_number: "Test" } }
    assert_redirected_to org_doc_url(@org, @doc)
  end

  test "should destroy doc" do
    assert_difference("Doc.count", -1) do
      delete org_doc_url(@org.id, @doc)
    end

    assert_redirected_to org_docs_url(@org.id)
  end

  test "should upload file with logged in user" do
    file = fixture_file_upload("test/fixtures/files/first.pdf", "application/pdf")

    post upload_org_docs_url(@org),
         params: {
           file: file,
           doc_info: {
             path: "/",
             org_id: @org.id,
             customer_id: customers(:one).id,
           },
         },
         headers: {
           Accept: "application/json",
         }

    assert_response :created
    assert_not_nil JSON.parse(response.body)["signed_id"]
  end

  test "should upload file with valid API key" do
    get logout_url

    file = fixture_file_upload("test/fixtures/files/first.pdf", "application/pdf")

    post upload_org_docs_url(@org),
         params: {
           file: file,
           doc_info: {
             path: "/",
             org_id: @org.id,
             customer_id: customers(:one).id,
             metadata: {
               bl_number: "123456",
               customer_number: "654321",
               container_number: "ABC123",
             },
           },
         },
         headers: {
           "X-API-Key": @user.api_key,
           Accept: "application/json",
         }

    assert_response :created
    assert_not_nil JSON.parse(response.body)["signed_id"]

    # Verify the created Doc record
    created_doc = Doc.last
    assert_equal "/", created_doc.path
    assert_equal "first.pdf", created_doc.name
    assert_equal @org, created_doc.orgs.first
  end

  test "should not upload file without API key" do
    get logout_url

    file = fixture_file_upload("test/fixtures/files/first.pdf", "application/pdf")

    post upload_org_docs_url(@org),
         params: {
           file: file,
           doc_info: {
             path: "/",
             org_id: @org.id,
           },
         },
         headers: {
           Accept: "application/json",
         }

    assert_response :unauthorized
  end

  test "should handle file upload errors" do
    post upload_org_docs_url(@org),
         params: { file: nil },
         headers: {
           "X-API-Key": @user.api_key,
           Accept: "application/json",
         }

    assert_response :bad_request
    assert_includes JSON.parse(response.body)["error"], "No file provided."
  end

  test "should delete blob when doc creation fails" do
    get logout_url

    file = fixture_file_upload("test/fixtures/files/first.pdf", "application/pdf")
    invalid_doc_info = {
      path: "/",
      org_id: @org.id,
      # Omitting required customer_id to cause failure
      metadata: {
        bl_number: "123456",
      },
    }

    assert_no_difference "ActiveStorage::Blob.count" do
      post upload_org_docs_url(@org),
           params: {
             file: file,
             doc_info: invalid_doc_info,
           },
           headers: {
             "X-API-Key": @user.api_key,
             Accept: "application/json",
           }
    end

    assert_response :unprocessable_entity
    assert_not_empty JSON.parse(response.body)["errors"]
  end
end
