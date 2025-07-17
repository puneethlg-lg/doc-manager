require "test_helper"
require_relative "doc_nav_context_test"

class CreateContextTest < DocNavContextTest
  def params(extra_fields = {})
    ActionController::Parameters.new({
                                       controller: "docs", action: "create",
                                       doc_info: {
                                         ids: "1,2,3",
                                         path: "/",
                                         org_id: "2",
                                       }.merge(extra_fields)
                                     })
  end

  def metadata
    { "foo" => { required: true, type: "string" },
      "bar" => { required: false, type: "integer" } }
  end

  def request(extra_data = {})
    req = { method: "POST" }.merge(extra_data)
    OpenStruct.new(req)
  end

  def metadata_template
    metadata.to_yaml.to_s
  end

  def metadata_params
    metadata.keys.map { |k| { k => "some_val" } }.reduce(:merge)
  end

  test_data_source(:org1) { orgs(:one) }
  test_data_source(:org2) { orgs(:two) }
  test_data_source(:user) { users(:one) }

  def setup
    user.orgs << org1
  end

  test "it defaults the folder to the root" do
    subject = base_class.new(params(org_id: org1.id),
                             session(user.id), request)
    assert subject.folder.eql? "/"
  end

  test "org id" do
    subject = base_class.new(params(org_id: org1.id),
                             session(user.id), request)
    assert subject.org_id.eql? org1.id
  end

  test "sanitized params" do
    subject = base_class.new(params(org_id: org1.id),
                             session(user.id), request)

    assert subject.sanitized_params.to_h.eql?({ "ids" => "1,2,3",
                                                "path" => "/",
                                                "org_id" => org1.id })
  end

  test "metadata" do
    org1.update_column(:metadata_template, metadata_template)
    subject = base_class.new(params(metadata_params),
                             session(user.id), request)
    assert subject.metadata.eql? metadata_params
  end
end
