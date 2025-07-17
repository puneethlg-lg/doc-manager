require "test_helper"

class UsersControllerTest < ActionDispatch::IntegrationTest
  setup do
    @org = orgs(:one)
    @admin_user = users(:admin)
    @regular_user = users(:regular)
    @user = users(:one)
    sign_in @admin_user
  end

  test "should get index" do
    get org_users_url(@org)
    assert_response :success
    assert_select "table tbody" do
      assert_select "tr", count: @org.users.count
    end
  end

  test "should get new" do
    get new_org_user_url(@org)
    assert_response :success
  end

  test "should fetch VFI Track user when email is provided" do
    email = "test@example.com"
    vfi_track_user = { "id" => 456, "username" => "test_user", "email" => email }

    VfiTrack::UserFetcher.stub :find_user_by_email, vfi_track_user do
      get new_org_user_url(@org, email: email)
      assert_response :success
      assert_select "input[name='user[name]'][value='test_user']"
      assert_select "input[name='user[vfi_track_id]'][value='456']"
    end
  end

  test "should handle VFI Track user fetching errors" do
    email = "error@example.com"

    VfiTrack::UserFetcher.stub :find_user_by_email, ->(*) { raise StandardError, "API Error" } do
      get new_org_user_url(@org, email: email)
      assert_response :success
      assert_select ".error-message", text: /Error fetching user from VFI Track: API Error/
    end
  end

  test "should create user with valid attributes" do
    assert_difference("User.count") do
      post org_users_url(@org),
           params: { user: { name: "New User", vfi_track_id: 123, admin: false } }
    end
    assert_redirected_to org_users_url(@org)
  end

  test "should restrict non-admin users from creating a user" do
    sign_in @regular_user
    assert_no_difference("User.count") do
      post org_users_url(@org),
           params: { user: { name: "Unauthorized User", vfi_track_id: 123, admin: false } }
    end
    assert_redirected_to root_url
    assert_equal "You are not authorized to perform this action.", flash[:error]
  end

  test "should not create user with invalid attributes" do
    assert_no_difference("User.count") do
      post org_users_url(@org), params: { user: { name: nil } }
    end
    assert_response :unprocessable_entity
  end

  test "should update user" do
    patch org_user_url(@org, @user), params: { user: { name: "Updated Name", admin: true } }
    assert_redirected_to org_user_url(@org, @user)
    @user.reload
    assert_equal "Updated Name", @user.name
    assert @user.admin?
  end

  test "should restrict non-admin users from updating a user" do
    sign_in @regular_user
    patch org_user_url(@org, @user), params: { user: { name: "Unauthorized Update" } }
    assert_redirected_to root_url
    assert_equal "You are not authorized to perform this action.", flash[:error]
    @user.reload
    assert_not_equal "Unauthorized Update", @user.name
  end

  test "should destroy user" do
    assert_difference("User.count", -1) do
      delete org_user_url(@org, @regular_user)
    end
    assert_redirected_to org_users_url(@org)
  end

  test "should restrict non-admin users from destroying a user" do
    sign_in @regular_user
    assert_no_difference("User.count") do
      delete org_user_url(@org, @user)
    end
    assert_redirected_to root_url
    assert_equal "You are not authorized to perform this action.", flash[:error]
  end

  test "should restrict access for non-admin users" do
    sign_in @regular_user
    get new_org_user_url(@org)
    assert_redirected_to root_url
    assert_equal "You are not authorized to perform this action.", flash[:error]
  end

  test "should paginate users" do
    # Assuming default per_page is 25 (Kaminari default), adjust if different
    per_page = User.default_per_page rescue 25
    total_users = per_page + 5
    org = orgs(:one)

    # Create enough users for pagination
    (total_users - org.users.count).times do |i|
      org.users.create!(name: "User_#{i}", vfi_track_id: 1000 + i)
    end

    get org_users_url(org), params: { page: 1 }
    assert_response :success
    assert_select "table tbody tr", count: per_page

    get org_users_url(org), params: { page: 2 }
    assert_response :success
    assert_select "table tbody tr", count: total_users - per_page
  end

  test "should filter users by search param in index" do
    org = orgs(:one)
    org.users.create!(name: "Alice Wonderland", vfi_track_id: 2001)
    org.users.create!(name: "Bob Builder", vfi_track_id: 2002)

    get org_users_url(org), params: { search: "Alice" }
    assert_response :success
    assert_select "table tbody tr", text: /Alice Wonderland/
    assert_select "table tbody tr", text: /Bob Builder/, count: 0
  end
end
