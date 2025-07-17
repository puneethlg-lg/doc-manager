require "azure_blob/client"
class Doc < ApplicationRecord
  include AASM
  has_many_attached :uploaded_files, dependent: :destroy
  has_and_belongs_to_many :orgs
  belongs_to :user
  belongs_to :customer, optional: true
  has_one :doc_content, dependent: :destroy

  store_accessor :metadata, :bl_number, :container_number, :broker_references

  delegate :customer_number, to: :customer, allow_nil: true

  validates :name, presence: true
  validates :path, presence: true
  validates :customer, presence: true, unless: :folder?
  validate :broker_reference_must_exist, unless: :folder?, on: :update
  has_many :events, -> { order(occurred_at: :desc) },
           class_name: "Doc::Event",
           dependent: :destroy

  after_save :send_file_to_storage, if: :should_send_file_to_storage?
  before_save :clear_manual_broker_reference_flags, if: :broker_reference?
  after_commit :process_ocr, on: %i[create update]
  after_commit :send_zip_to_stitcher, on: :create
  after_commit :process_fetch_and_update_broker_reference_job, on: :update

  scope :filter_by_status, lambda { |status|
    where(status: status) if status.present?
  }
  scope :for_three_months, -> { where("created_at >= ?", 3.months.ago) }
  scope :with_no_broker_reference, -> { where(broker_reference: [nil, ""]) }
  scope :manual_broker_ref_required, -> { where(status: :requires_manual_broker_ref) }
  scope :manual_broker_ref_not_required, -> { where.not(status: :requires_manual_broker_ref) }
  scope :pending_broker_ref, lambda {
    for_three_months
      .with_no_broker_reference
      .manual_broker_ref_not_required
  }

  aasm column: "status" do
    # Common initial state
    state :created, initial: true

    # ZIP flow
    state :pending_pdf_stitcher
    state :sent_pdf_stitcher
    state :pdf_stitcher_successful
    state :pdf_stitcher_failed

    # PDF flow
    state :pending_ocr
    state :sent_to_ocr
    state :ocr_success
    state :ocr_failed

    # Common downstream states
    state :no_broker_ref
    state :requires_manual_broker_ref
    state :pending_to_cmus
    state :sent_to_cmus

    # Events for ZIP
    # we can initiate sticher process only if zip file is present
    event :initiate_stitcher, guards: [:only_zip_file_uploaded?] do
      transitions from: %i[created pdf_stitcher_failed], to: :pending_pdf_stitcher
    end

    event :send_to_stitcher do
      transitions from: %i[pending_pdf_stitcher pdf_stitcher_failed], to: :sent_pdf_stitcher
    end

    event :stitch_success do
      transitions from: :sent_pdf_stitcher, to: :pdf_stitcher_successful
    end

    event :stitch_failed do
      transitions from: %i[pending_pdf_stitcher sent_pdf_stitcher], to: :pdf_stitcher_failed
    end

    # Events for PDF
    event :initiate_ocr, guards: [:has_pdf?] do
      transitions from: %i[created pdf_stitcher_successful pdf_stitcher_failed],
                  to: :pending_ocr
    end

    event :send_to_ocr do
      transitions from: :pending_ocr, to: :sent_to_ocr
    end

    event :ocr_successful do
      transitions from: :sent_to_ocr, to: :ocr_success
    end

    event :ocr_failed do
      transitions from: :sent_to_ocr, to: :ocr_failed
    end

    event :mark_no_broker_ref, guards: [:no_broker_reference?] do
      transitions from: %i[ocr_success ocr_failed], to: :no_broker_ref
    end

    event :fetch_broker_references, guards: [:can_fetch_broker_reference?] do
      transitions from: %i[ocr_success ocr_failed no_broker_ref], to: :no_broker_ref

      after do
        FetchAndUpdateBrokerReferenceJob.perform_later(id)
      end
    end

    event :mark_manual_broker_ref_required do
      transitions from: %i[no_broker_ref], to: :requires_manual_broker_ref
    end

    event :initiate_to_cmus do
      transitions from: %i[ocr_success ocr_failed no_broker_ref requires_manual_broker_ref],
                  to: :pending_to_cmus
    end

    event :mark_sent_to_cmus do
      transitions from: :pending_to_cmus, to: :sent_to_cmus
    end

    event :cmus_upload_failed do
      transitions from: :pending_to_cmus, to: :send_to_cmus_failed
    end
  end

  def only_zip_file_uploaded?
    uploaded_files.size == 1 && uploaded_files.first.content_type == "application/zip"
  end

  def has_pdf?
    uploaded_files.any? { |file| file.content_type == "application/pdf" }
  end

  def folder?
    name.eql? ".keep"
  end

  def record_event!(action, actor: nil,
                    record: nil, extra: {}, throttle_within: nil)
    if throttle_within.present?
      existing = events.find_by(
        action: action,
        record: record,
        actor: actor,
        occurred_at: throttle_within.ago..,
      )
      return existing if existing&.touch(:occurred_at)
    end

    events.create!(
      action: action,
      record: record,
      actor: actor,
      extra: extra,
    )
  end

  def self.path_depth_sql
    sanitize_sql_array(["(length(path) - coalesce(nullif(length(replace(path, ?, ?)), 0), 1))",
                        "/", ""])
  end

  def self.folder_depth_sql(folder)
    sanitize_sql_array(["(length(?) - coalesce(nullif(length(replace(?, '/', '')), 0), 1))",
                        folder, folder])
  end

  def self.with_path_depth
    select("#{path_depth_sql} as path_depth")
  end

  def self.with_folder_depth(folder)
    select("#{folder_depth_sql(folder)} as folder_depth")
  end

  def self.with_depths(folder)
    with_path_depth.with_folder_depth(folder)
  end

  def self.files_in(folder)
    where(path: folder).where_not_hidden
  end

  def self.where_not_hidden
    where("docs.name != '.keep'")
  end

  def self.where_subfolders_of(folder)
    replace = "/"
    replace_with = ""
    path_sql = path_depth_sql
    where(
      path_sql +
      sanitize_sql_array(
        [" = (length(?) - coalesce(nullif(length(replace(?, ?, ?)), 0), 1)) + 1",
         folder,
         folder, replace, replace_with],
      ),
    )
  end

  def self.folders_in(folder)
    sel = "docs.path, concat(left(string_agg(users.name, ','), 50), '...') " \
          "as usernames, max(docs.updated_at) as updated_at"
    with_depths(folder).joins(:user).select(sel)
                       .where_subfolders_of(folder)
                       .where("path LIKE ?", "#{folder}%").group(:path)
  end

  def self.folder_search(org_id, query, content_query = nil)
    sel = "docs.path, concat(left(string_agg(users.name, ','), 50), '...') " \
          "as usernames, max(docs.updated_at) as updated_at"

    results = with_org(org_id)
              .joins(:user)
              .where("docs.path ILIKE ?", "%#{query}%")

    if content_query.present?
      results = results.joins(:doc_content)
                       .where("doc_contents.full_content ILIKE ?", "%#{content_query}%")
    end

    results.select(sel).group(:path)
  end

  def self.file_search(org_id, query, content_query = nil)
    results = with_org(org_id)
              .joins(:customer)

    if query.present?
      pattern = "%#{query}%"
      meta_conditions = org_metadata_search(org_id, query).arel.constraints.reduce(:or)
      results = results.where(
        meta_conditions
        .or(arel_table[:name].matches(pattern))
        .or(arel_table[:broker_reference].matches(pattern))
        .or(Customer.arel_table[:customer_number].matches(pattern)),
      )
    elsif content_query.present?
      begin
        # Without sanitization → "#{content_query.split.map...}" will include '&', '|', '!', etc.
        # PG::SyntaxError (ERROR:  syntax error in tsquery: "Manish:* & &:* & Johari:*"
        # for ex. Seach text "Manish & Johari"
        terms = content_query.scan(/\w+/).map { |term| "#{term}:*" }.join(" & ")
        results = results.joins(:doc_content)
                         .where("to_tsvector('english', doc_contents.full_content) " \
                                "@@ to_tsquery(?)", terms)
      rescue StandardError => e
        Rails.logger.error("TSQuery error: #{e.message}")
        results = results.none
      end
    end

    results.distinct
  end

  def self.org_metadata_search(org_id, query)
    org = Org.where(id: org_id)
    return Doc.none unless org.present?

    metadata = YAML.safe_load(org.first.metadata_template, permitted_classes: [Symbol])

    return Doc.none unless metadata

    clause = ""
    metadata.keys.each_with_index do |key, index|
      clause += sanitize_sql_array(["metadata->>? ILIKE ?", key, "%#{query}%"])
      clause += " OR " if index < (metadata.keys.size - 1)
    end

    where(clause)
  end

  def self.with_org(id)
    joins(:docs_orgs).where({ docs_orgs: { org_id: id } })
  end

  def self.with_metadata
    joins("JOIN (select docs.id, jsonb_each(docs.metadata) " \
          "as metadata_col from docs) AS md ON md.id = docs.id")
  end

  def self.with_customer
    left_joins(:customer)
  end

  # Returns the first attached PDF file (or nil if none)
  def pdf_file
    uploaded_files.find { |file| file.content_type == "application/pdf" }
  end

  # Returns the first attached ZIP file (or nil if none)
  def zip_file
    uploaded_files.find { |file| file.content_type == "application/zip" }
  end

  def process_ocr
    return unless has_pdf?
    return unless may_initiate_ocr?

    initiate_ocr!
    ProcessDocWithOcrJob.perform_later(id)
  end

  def send_zip_to_stitcher
    return unless only_zip_file_uploaded?
    return unless may_initiate_stitcher?

    initiate_stitcher!
    PushZipToQueueJob.perform_later(id)
  end

  def record_pdf_processing(pdf_processing_response)
    record_event!(:pdf_processing, actor: User.system, record: self,
                                   extra: { pdf_processing_response: pdf_processing_response })
  end

  private

  def send_file_to_storage
    PushDocToStorageJob.perform_later(id)
  end

  def should_send_file_to_storage?
    return false unless saved_change_to_broker_reference?

    old_value = saved_change_to_broker_reference[0].presence
    new_value = saved_change_to_broker_reference[1].presence
    old_value != new_value && has_pdf?
  end

  def broker_reference_must_exist
    return if broker_reference.blank?

    return if VfiTrack::BrokerReferenceValidator.valid?(customer_number, broker_reference)

    errors.add(:broker_reference, "is invalid")
  end

  def process_fetch_and_update_broker_reference_job
    return unless no_broker_ref? || requires_manual_broker_ref?

    FetchAndUpdateBrokerReferenceJob.perform_later(id)
  end

  def no_broker_reference?
    broker_reference.blank?
  end

  def clear_manual_broker_reference_flags
    self[:metadata] = metadata.except("broker_references")
  end

  def can_fetch_broker_reference?
    has_pdf? && broker_reference.blank?
  end
end
