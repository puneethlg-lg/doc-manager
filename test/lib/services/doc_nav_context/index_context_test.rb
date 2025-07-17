require "test_helper"
require_relative "doc_nav_context_test"

class IndexContextTest < DocNavContextTest
  setup do
    @org = orgs(:one)
    @user = users(:one)
  end

  def params(extra_fields = {})
    ActionController::Parameters.new({ "controller" => "docs", "action" => "index",
                                       "org_id" => @org.id }.merge(extra_fields))
  end

  def session(user_id_override = nil)
    id ||= user_id_override || @user.id
    { current_user_id: id }.with_indifferent_access
  end

  def request(extra_data = {})
    req = { method: "GET" }.merge(extra_data)
    OpenStruct.new(req)
  end

  def do_file_setup!(folder: "/")
    doc = docs(:one)
    doc.update_column(:path, folder)
    doc.orgs << @org
    doc
  end

  test "it defaults the folder to the root" do
    subject = base_class.new(params, session, request)
    assert subject.folder.eql? "/"
  end

  test "it sets the folder according to path param" do
    subject = base_class.new(params(path: "/foo"), session, request)
    assert subject.folder.eql? "/foo"
  end

  test "it sets the previous folder according to path param" do
    subject = base_class.new(params(path: "/foo/bar"), session, request)
    assert subject.previous_folder.eql? "/foo"
  end

  test "files" do
    subject = base_class.new(params, session, request)
    doc = do_file_setup!
    assert subject.files.include? doc
  end

  test "files includes user info" do
    subject = base_class.new(params, session, request)
    doc = do_file_setup!
    assert subject.files.include? doc
  end

  test "subfolders" do
    subject = base_class.new(params, session, request)
    do_file_setup!(folder: "/foo")
    assert subject.subfolders[0].path.eql? "/foo"
  end

  test "org in params takes precedence over user org" do
    org1 = orgs(:one)
    org2 = orgs(:two)
    user = users(:one)

    subject = base_class.new(params(org_id: org1.id),
                             session(user.id), request)
    user.orgs << org2

    assert subject.org.eql? org1
  end

  test "org id" do
    org1 = orgs(:one)
    orgs(:two)
    user = users(:one)

    subject = base_class.new(params(org_id: org1.id),
                             session(user.id), request)
    user.orgs << org1

    assert subject.org_id.eql? org1.id
  end

  test "sanitized params" do
    subject = base_class.new(params, session, request)
    assert subject.sanitized_params.eql? params
  end

  test "metadata" do
    user = users(:one)
    org1 = orgs(:one)

    user.orgs << org1
    subject = base_class.new(params, session(user.id), request)
    assert subject.metadata.nil?
  end

  test "customer_id returns direct customer_id from params" do
    customer = customers(:one)
    context = base_class.new(
      ActionController::Parameters.new(
        doc_info: { customer_id: customer.id },
      ),
      session,
      OpenStruct.new(method: "POST"),
    )

    assert_equal customer.id, context.customer_id
  end

  test "customer_id returns id from customer_number lookup" do
    customer = customers(:one)
    customer.update!(customer_number: "ABC123")

    context = base_class.new(
      ActionController::Parameters.new(
        doc_info: { customer_number: "ABC123" },
      ),
      session,
      OpenStruct.new(method: "POST"),
    )

    assert_equal customer.id, context.customer_id
  end

  test "customer_id returns nil when customer not found" do
    context = base_class.new(
      ActionController::Parameters.new(
        doc_info: { customer_number: "NONEXISTENT" },
      ),
      session,
      OpenStruct.new(method: "POST"),
    )

    assert_nil context.customer_id
  end
end
