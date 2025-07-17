require "test_helper"

class NewDocTest < ActiveSupport::TestCase
  def params(extra_fields = {})
    ActionController::Parameters.new({
                                       controller: "docs", action: "create",
                                       doc_info: {
                                         ids: signed_ids.join(","),
                                         path: "/",
                                         org_id: org1.id,
                                         customer_id: customers(:one).id,
                                       }.merge(extra_fields)
                                     })
  end

  test_data_source(:user) { users(:one) }
  test_data_source(:org1) { orgs(:one) }
  test_data_source(:signed_ids) do
    [ActiveStorage::Blob.first].map(&:signed_id)
  end

  def session(user_id_override = nil)
    id ||= user_id_override || user.id
    { current_user_id: id }.with_indifferent_access
  end

  def request(extra_data = {})
    req = { method: "POST" }.merge(extra_data)
    OpenStruct.new(req)
  end

  def nav_context(user_id = nil)
    Services::DocNavContext.new(params(metadata_params),
                                session(user_id), request)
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

  test "it creates docs" do
    subject = Services::DocCreator.new(nav_context)
    subject.call!

    assert_equal Doc.count, 1
  end

  test "the docs correspond to params" do
    subject = Services::DocCreator.new(nav_context)
    subject.call!

    res = Doc.all.map do |doc|
      doc.uploaded_files.map { |file| signed_ids.include?(file.blob.signed_id) }
    end.flatten

    assert res.all? true
  end

  test "it reports errors" do
    subject = Services::DocCreator.new(nav_context)

    blank_doc = Doc.new

    subject.stub :new_doc, blank_doc do
      subject.call!
      assert_equal 1, subject.errors.count
    end
  end

  test "the errors contain the filenames" do
    subject = Services::DocCreator.new(nav_context)

    blank_doc = Doc.new
    blob_filenames = [ActiveStorage::Blob.first].map(&:filename).map(&:to_s)
    subject.stub :new_doc, blank_doc do
      subject.call!
      error_filenames = subject.errors.map(&:split).map(&:first)
      assert error_filenames.sort.eql?(blob_filenames.sort)
    end
  end

  test "it creates a doc with a zip if multiple blobs are uploaded" do
    all_signed_ids = ActiveStorage::Blob.all.map(&:signed_id)

    # Create a custom context with all IDs for this test only
    custom_params = params
    custom_params[:doc_info][:ids] = all_signed_ids.join(",")
    custom_context = Services::DocNavContext.new(custom_params, session, request)

    subject = Services::DocCreator.new(custom_context)
    subject.call!

    doc = Doc.last
    assert doc.uploaded_files.attached?
    assert_equal 1, doc.uploaded_files.count
    assert doc.uploaded_files.first.filename.to_s.ends_with?(".zip")
  end
end
