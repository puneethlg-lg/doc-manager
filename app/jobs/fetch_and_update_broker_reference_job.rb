class FetchAndUpdateBrokerReferenceJob < ApplicationJob
  def perform(doc_id)
    doc = Doc.find_by(id: doc_id)
    return unless should_process?(doc)

    doc.record_event!(:fetching_broker_reference, actor: User.system, record: doc)

    handle_broker_reference(doc)

    doc.record_event!(:broker_reference_fetch_completed, actor: User.system, record: doc)
  rescue StandardError => e
    Rails.logger.error("Failed to fetch/update broker_reference for Doc #{doc_id}: #{e.message}")
  end

  private

  def should_process?(doc)
    doc.present? && doc.has_pdf? && doc.broker_reference.blank? && doc.no_broker_ref?
  end

  def handle_broker_reference(doc)
    refs = VfiTrack::BrokerReferenceFetcher.find_broker_references(doc.bl_number,
                                                                   doc.customer_number)

    case refs.size
    when 0
      handle_no_references(doc)
    when 1
      handle_unique_reference(doc, refs.first)
    else
      handle_multiple_references(doc, refs)
    end
  end

  def handle_no_references(doc)
    # do nothing
  end

  def handle_unique_reference(doc, reference)
    return unless doc.update(broker_reference: reference)

    doc.record_event!(:broker_reference_auto_filled, actor: User.system, record: doc)
  end

  def handle_multiple_references(doc, refs)
    Rails.logger.warn("Multiple broker references found for " \
                      "BL #{doc.bl_number}, customer #{doc.customer_number}")
    doc.mark_manual_broker_ref_required! if doc.may_mark_manual_broker_ref_required?
    doc.record_event!(:broker_reference_not_unique, actor: User.system, record: doc,
                                                    extra: { broker_references: refs })
  end
end
