require "test_helper"

class OrgsControllerTest < ActionDispatch::IntegrationTest
  setup do
    @org = orgs(:one)
    @admin_user = users(:admin)
    @regular_user = users(:regular)
    sign_in(@admin_user)
  end

  test "should get index" do
    get orgs_url
    assert_response :success
  end

  test "should get new" do
    get new_org_url
    assert_response :success
  end

  test "should create org" do
    assert_difference("Org.count") do
      post orgs_url, params: { org: { metadata_template: @org.metadata_template, name: @org.name } }
    end

    assert_redirected_to org_url(Org.last)
  end

  test "should restrict non-admin users from creating an org" do
    sign_in @regular_user
    assert_no_difference("Org.count") do
      post orgs_url,
           params: { org: { metadata_template: @org.metadata_template, name: "Unauthorized Org" } }
    end
    assert_redirected_to root_url
    assert_equal "You are not authorized to perform this action.", flash[:error]
  end

  test "should show org" do
    get org_url(@org)
    assert_response :success
  end

  test "should get edit" do
    get edit_org_url(@org)
    assert_response :success
  end

  test "should update org" do
    patch org_url(@org),
          params: { org: { metadata_template: @org.metadata_template, name: @org.name } }
    assert_redirected_to org_url(@org)
  end

  test "should restrict non-admin users from updating an org" do
    sign_in @regular_user
    patch org_url(@org),
          params: { org: { metadata_template: @org.metadata_template,
                           name: "Unauthorized Update" } }
    assert_redirected_to root_url
    assert_equal "You are not authorized to perform this action.", flash[:error]
    @org.reload
    assert_not_equal "Unauthorized Update", @org.name
  end

  test "should destroy org" do
    assert_difference("Org.count", -1) do
      delete org_url(@org)
    end

    assert_redirected_to orgs_url
  end

  test "should restrict non-admin users from destroying an org" do
    sign_in @regular_user
    assert_no_difference("Org.count") do
      delete org_url(@org)
    end
    assert_redirected_to root_url
    assert_equal "You are not authorized to perform this action.", flash[:error]
  end
end
