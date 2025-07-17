require "test_helper"

class FolderCreatorTest < ActiveSupport::TestCase
  def params(extra_fields = {})
    ActionController::Parameters.new({
                                       controller: "docs", action: "create",
                                       doc_info: {
                                         ids: [],
                                         path: "/",
                                         org_id: org1.id,
                                         folder_name: folder,
                                       }.merge(extra_fields)
                                     })
  end

  test_data_source(:user) { users(:one) }
  test_data_source(:org1) { orgs(:one) }
  test_data_source(:request) { OpenStruct.new(method: "POST") }

  def session(user_id_override = nil)
    id ||= user_id_override || user.id
    { current_user_id: id }.with_indifferent_access
  end

  def nav_context(user_id = nil)
    Services::DocNavContext.new(params, session(user_id), request)
  end

  def setup
    Doc.delete_all
    org1.metadata_template = metadata_template
    org1.save!

    user.orgs << org1
  end

  def metadata
    { "foo" => { required: true, type: "string" },
      "bar" => { required: false, type: "integer" } }
  end

  def metadata_template
    metadata.to_yaml.to_s
  end

  def metadata_params
    metadata.keys.map { |k| { k => "some_val" } }.reduce(:merge)
  end

  def folder(name = "/foo")
    name
  end

  test "creates a folder" do
    subject = Services::FolderCreator.new(nav_context)
    subject.call!
    assert Doc.where(path: folder).present?, true
  end

  test "creates a .keep file" do
    subject = Services::FolderCreator.new(nav_context)
    subject.call!
    assert Doc.where(path: folder, name: ".keep").present?, true
  end

  test "it records an event" do
    subject = Services::FolderCreator.new(nav_context)
    subject.call!
    doc = Doc.where(path: folder, name: ".keep").first
    event = doc.events.first
    assert event.action.eql?("folder_created")
  end

  test "it records errors" do
    empty_doc = Doc.new
    subject = Services::FolderCreator.new(nav_context)
    subject.stub(:new_doc, empty_doc) do |stubbed|
      stubbed.call!

      assert stubbed.errors.present?
    end
  end
end
