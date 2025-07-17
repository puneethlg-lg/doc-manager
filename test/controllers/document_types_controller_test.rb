require "test_helper"

class DocumentTypesControllerTest < ActionDispatch::IntegrationTest
  setup do
    @document_type = document_types(:one)
    @admin_user = users(:admin)
    @regular_user = users(:regular)
    sign_in @admin_user
  end

  test "should get index" do
    get document_types_url
    assert_response :success
    assert_select "table tbody" do
      assert_select "tr", count: DocumentType.count
    end
  end

  test "should get new" do
    get new_document_type_url
    assert_response :success
  end

  test "should create document_type with valid attributes" do
    assert_difference("DocumentType.count") do
      post document_types_url, params: { document_type: { name: "New Document Type" } }
    end
    assert_redirected_to document_types_url
    assert_equal "Document type was successfully created.", flash[:notice]
  end

  test "should restrict non-admin users from creating a document_type" do
    sign_in @regular_user
    assert_no_difference("DocumentType.count") do
      post document_types_url, params: { document_type: { name: "Unauthorized Document Type" } }
    end
    assert_redirected_to root_url
    assert_equal "You are not authorized to perform this action.", flash[:error]
  end

  test "should not create document_type with invalid attributes" do
    assert_no_difference("DocumentType.count") do
      post document_types_url, params: { document_type: { name: "" } }
    end
    assert_response :success # Renders the new template
    assert_select ".error-message", count: 1
  end

  test "should show document_type" do
    get document_type_url(@document_type)
    assert_response :success
  end

  test "should search document_types by name" do
    # Create document types with distinctive names for testing search
    DocumentType.create!(name: "Invoice")
    DocumentType.create!(name: "Bill of Lading")
    DocumentType.create!(name: "Certificate of Origin")

    # Test search for "invoice"
    get document_types_url, params: { search: "invoice" }
    assert_response :success
    assert_select "table tbody tr", count: 1

    # Test search for "bill"
    get document_types_url, params: { search: "bill" }
    assert_response :success
    assert_select "table tbody tr", count: 1

    # Test search for "cert"
    get document_types_url, params: { search: "cert" }
    assert_response :success
    assert_select "table tbody tr", count: 1

    # Test partial match
    get document_types_url, params: { search: "of" }
    assert_response :success
    # Should find both "Bill of Lading" and "Certificate of Origin"
    assert_select "table tbody tr", count: 2

    # Test case insensitivity
    get document_types_url, params: { search: "INVOICE" }
    assert_response :success
    assert_select "table tbody tr", count: 1
  end

  test "should get edit" do
    get edit_document_type_url(@document_type)
    assert_response :success
  end

  test "should update document_type" do
    patch document_type_url(@document_type),
          params: { document_type: { name: "Updated Document Type" } }
    assert_redirected_to document_type_url(@document_type)
    assert_equal "Document type was successfully updated.", flash[:notice]
    @document_type.reload
    assert_equal "Updated Document Type", @document_type.name
  end

  test "should restrict non-admin users from updating a document_type" do
    sign_in @regular_user
    patch document_type_url(@document_type),
          params: { document_type: { name: "Unauthorized Update" } }
    assert_redirected_to root_url
    assert_equal "You are not authorized to perform this action.", flash[:error]
    @document_type.reload
    assert_not_equal "Unauthorized Update", @document_type.name
  end

  test "should destroy document_type" do
    assert_difference("DocumentType.count", -1) do
      delete document_type_url(@document_type)
    end
    assert_redirected_to document_types_url
    assert_equal "Document type was successfully deleted.", flash[:notice]
  end

  test "should restrict non-admin users from destroying a document_type" do
    sign_in @regular_user
    assert_no_difference("DocumentType.count") do
      delete document_type_url(@document_type)
    end
    assert_redirected_to root_url
    assert_equal "You are not authorized to perform this action.", flash[:error]
  end

  test "should restrict access for non-admin users to new and edit pages" do
    sign_in @regular_user
    get new_document_type_url
    assert_redirected_to root_url
    assert_equal "You are not authorized to perform this action.", flash[:error]

    get edit_document_type_url(@document_type)
    assert_redirected_to root_url
    assert_equal "You are not authorized to perform this action.", flash[:error]
  end

  test "should paginate document_types" do
    # Assuming default per_page is 25 (Kaminari default), adjust if different
    per_page = DocumentType.default_per_page rescue 25
    total_types = per_page + 5

    # Create enough document types for pagination
    (total_types - DocumentType.count).times do |i|
      DocumentType.create!(name: "Document Type #{i}")
    end

    get document_types_url, params: { page: 1 }
    assert_response :success
    assert_select "table tbody tr", count: per_page

    get document_types_url, params: { page: 2 }
    assert_response :success
    assert_select "table tbody tr", count: total_types - per_page
  end
end
