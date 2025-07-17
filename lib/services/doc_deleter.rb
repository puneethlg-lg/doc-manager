module Services
  class DocDeleter
    include CompoundIdParsing

    attr_reader :context, :errors

    def initialize(context)
      @context = context
      @errors = []
    end

    def call!
      begin
        Doc.destroy_by(id: file_ids) if file_ids.present?
        Doc.destroy_by(folder_where_clause) if folder_where_clause.present?
      rescue StandardError => e
        errors.push(e.message)
      end

      self
    end
  end
end
