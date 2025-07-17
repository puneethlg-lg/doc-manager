require "test_helper"

class MetadataAdderTest < ActiveSupport::TestCase
  def params(extra_fields = {})
    ActionController::Parameters.new({
                                       controller: "docs", action: "create",
                                       doc_info: {
                                         ids: doc_ids.join(","),
                                         path: "/",
                                         org_id: org1.id,
                                       }.merge(extra_fields)
                                     })
  end

  test_data_source(:user) { users(:one) }
  test_data_source(:org1) { orgs(:one) }
  test_data_source(:request) { OpenStruct.new(method: "POST") }

  # Take only 3 docs so the last doc can be handled
  # by virtue of it being underneath the subfolder
  test_data_source(:doc_ids) do
    docs = Doc.all
    doc1 = "file_#{docs.first.id}"
    doc2 = "file_#{docs.second.id}"
    doc3 = "folder_#{docs.third.path}"
    [doc1, doc2, doc3]
  end

  def session(user_id_override = nil)
    id ||= user_id_override || user.id
    { current_user_id: id }.with_indifferent_access
  end

  def nav_context(user_id = nil)
    Services::DocNavContext.new(params(metadata_params), session(user_id), request)
  end

  def setup
    Doc.destroy_all
    Doc.create!(name: "doc 1", path: folder, user: user, customer: customers(:one))
    Doc.create!(name: "doc 2", path: folder, user: user, customer: customers(:one))
    Doc.create!(name: ".keep", path: "#{folder}/subfolder", user: user,
                customer: customers(:one))
    Doc.create!(name: "doc 3", path: "#{folder}/subfolder", user: user,
                customer: customers(:one))

    org1.metadata_template = metadata_template
    org1.save!

    user.orgs << org1
  end

  def teardown
    Doc.destroy_all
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

  test "it updates metadata for files and folders" do
    subject = Services::MetadataAdder.new(nav_context)
    subject.call!

    assert Doc.all.all?(&:metadata?)
  end

  test "it uses the metadata from params" do
    subject = Services::MetadataAdder.new(nav_context)
    subject.call!

    assert_equal(Doc.all.pluck(:metadata).uniq.first, metadata_params)
  end

  test "it records events" do
    subject = Services::MetadataAdder.new(nav_context)
    subject.call!

    events = Doc.all.map { |d| d.events.first.action }

    assert_equal(events, %w[metadata_updated metadata_updated
                            metadata_updated metadata_updated])
  end
end
