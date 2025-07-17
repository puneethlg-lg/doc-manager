module Services
  class FolderCreator
    attr_reader :context, :errors

    def initialize(context)
      @context = context
      @errors = []
    end

    def call!
      return self if existing_doc.present?

      doc = new_doc
      ActiveRecord::Base.transaction do
        if doc.save
          doc.record_event!(:folder_created, actor: @context.current_user, record: doc)
        else
          @errors.push "#{new_folder_name} could not be created: #{doc.errors.to_a.join ','}"
        end
      end
      self
    end

    def new_folder_path
      @new_folder_path ||= @context.sanitized_params[:path] + new_folder_name
    end

    def new_folder_name
      @new_folder_name ||= @context.sanitized_params[:folder_name].gsub("/", "")
    end

    def existing_doc
      @existing_doc ||= Doc.where(path: new_folder_path, name: ".keep")
    end

    def new_doc
      doc = Doc.new(path: new_folder_path, name: ".keep")
      doc.user_id = @context.current_user.id
      doc.orgs << @context.org

      doc
    end
  end
end
