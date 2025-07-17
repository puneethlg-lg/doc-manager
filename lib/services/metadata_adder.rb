module Services
  class MetadataAdder
    include CompoundIdParsing

    attr_reader :context, :errors

    def initialize(context)
      @context = context
      @errors = []
    end

    def call!
      begin
        do_updates! Doc.where(id: file_ids) if file_ids.present?
        do_updates! Doc.where(folder_where_clause) if folder_where_clause.present?
      rescue StandardError => e
        errors.push(e.message)
      end

      self
    end

    private

    def do_updates!(arel)
      meta = @context.metadata.to_h
      ActiveRecord::Base.transaction do
        arel.update_all(metadata: meta)

        arel.each do |item|
          item.record_event!(:metadata_updated,
                             actor: @context.current_user,
                             record: item, extra: meta)
        end
      end
    end
  end
end
