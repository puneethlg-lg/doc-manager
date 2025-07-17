class AutoUpdateBrokerReferencesJob < ApplicationJob
  def perform
    Doc.where_not_hidden.pending_broker_ref.find_in_batches(batch_size: 100) do |docs|
      docs.each do |doc|
        Rails.logger.info "Processing AutoUpdateBrokerReferencesJob for Doc ID: #{doc.id}"
        FetchAndUpdateBrokerReferenceJob.perform_later(doc.id)
      end
      sleep 1 # wait for a second after enquesing 100 docs
    end
  end
end
