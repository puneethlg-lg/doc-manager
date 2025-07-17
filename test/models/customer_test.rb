require "test_helper"

class CustomerTest < ActiveSupport::TestCase
  test "active scope returns only active customers" do
    active_customer = Customer.create(customer_number: "CUST001", active: true)
    inactive_customer = Customer.create(customer_number: "CUST002", active: false)

    result = Customer.active

    assert_includes result, active_customer
    refute_includes result, inactive_customer
  end
end
