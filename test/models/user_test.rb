require "test_helper"

class UserTest < ActiveSupport::TestCase
  test "admin validation accepts true or false" do
    user = User.new(name: "Test User", admin: true)
    assert user.valid?

    user.admin = false
    assert user.valid?
  end

  test "admin validation rejects nil or invalid values" do
    user = User.new(name: "Test User", admin: nil)
    refute user.valid?
    assert_includes user.errors[:admin], "is not included in the list"

    # When it's not a boolean, rails will coerce it to true
    user.admin = "something"
    assert user.valid?
    assert user.admin?
  end
end
