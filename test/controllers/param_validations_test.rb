require "test_helper"

class ParamValidationsTest < ActiveSupport::TestCase
  def default_params
    ActionController::Parameters.new({ name: "Test", age: 1, role: "tester" })
  end

  def default_validateable_params
    [ValidateableParam.new(:name, /Test/, true),
     ValidateableParam.new(:age, /\d+/, false)]
  end

  def subject(validateable_params: default_validateable_params, params: default_params)
    ParamValidations.new(validateable_params, params).call
  end

  test "valid params" do
    assert subject.values.all?
  end

  test "with an invalid param" do
    test_params = default_params.merge(age: "foo")
    assert_not subject(params: test_params).values.all?
  end

  test "with a unrequired missing param" do
    test_params = default_params.merge(age: nil)
    assert subject(params: test_params).values.all?
  end

  test "with a required missing param" do
    test_params = default_params.dup
    test_params.delete(:name)
    assert_not subject(params: test_params).values.all?
  end
end
