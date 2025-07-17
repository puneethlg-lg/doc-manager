module Services
  class DocNavContext
    attr_reader :params, :session, :request

    def initialize(params, session, request)
      @params = params
      @session = session
      @request = request
    end

    def folder
      @folder ||= sanitized_params[:path] || "/"
    end

    def previous_folder
      last_slash = folder.rindex("/")
      return "/" unless last_slash

      @previous_folder ||= last_slash.eql?(0) ? "/" : folder[0..(last_slash - 1)]
    end

    def files
      @files ||= Doc.files_in(folder)
                    .filter_by_status(params[:status])
                    .joins(:user, :docs_orgs).where(docs_orgs: { org_id: org_id })
                    .order(updated_at: :desc)
                    .page(params[:page])
    end

    def subfolders
      @subfolders ||= Doc.folders_in(folder)
                         .joins(:user, :docs_orgs).where(docs_orgs: { org_id: org_id })
    end

    def org
      @org ||= override_default_org? ? params_org : default_org
    end

    def org_id
      return nil unless org

      org.id
    end

    def sanitized_params
      return params if request.method.eql? "GET"

      post_params
    end

    def metadata
      field_params = sanitized_params.slice(*org_doc_fields)

      return nil if field_params.empty?

      field_params.to_h
    end

    def current_user
      return nil unless current_user_id

      @current_user ||= User.find(current_user_id)
    end

    def current_user_id
      session[:current_user_id]
    end

    def customer_id
      return sanitized_params[:customer_id] if sanitized_params[:customer_id].present?

      customer_number = sanitized_params[:customer_number]
      customer = Customer.active.find_by(customer_number: customer_number)
      customer&.id
    end

    def broker_reference
      sanitized_params[:broker_reference]
    end

    private

    def override_default_org?
      return false unless params[:org_id]

      !(params[:org_id].eql? default_org.id.to_s)
    end

    def params_org
      Org.find(sanitized_params[:org_id].to_i)
    end

    def default_org
      @default_org ||= current_user&.default_org
    end

    def org_doc_fields
      @org_doc_fields ||= org.metadata_fields
    end

    def post_params
      extra_fields = %w[ids path org_id folder_name search customer_id customer_number
                        broker_reference]
      params.require(:doc_info).permit(org_doc_fields + extra_fields)
    end
  end
end
