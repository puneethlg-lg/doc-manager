require "test_helper"

class AdminConstraintTest < ActiveSupport::TestCase
  setup do
    @admin_user = users(:admin)
    @regular_user = users(:regular)
  end

  test "matches? returns true for admin user" do
    request = Minitest::Mock.new
    request.expect(:session, { current_user_id: @admin_user.id })

    assert AdminConstraint.matches?(request)
    request.verify
  end

  test "matches? returns false for non-admin user" do
    request = Minitest::Mock.new
    request.expect(:session, { current_user_id: @regular_user.id })

    refute AdminConstraint.matches?(request)
    request.verify
  end

  test "matches? returns false when no user is logged in" do
    request = Minitest::Mock.new
    request.expect(:session, {})

    refute AdminConstraint.matches?(request)
    request.verify
  end
end
