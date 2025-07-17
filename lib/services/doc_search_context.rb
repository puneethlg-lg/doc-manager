module Services
  class DocSearchContext < DocNavContext
    def files
      Doc.file_search(
        org_id,
        sanitized_params[:search],
        sanitized_params[:content_search],
      )
         .filter_by_status(params[:status])
         .order(updated_at: :desc)
         .page(params[:page])
    end

    def subfolders
      return if sanitized_params[:content_search]

      Doc.folder_search(org_id, sanitized_params[:search],
                        sanitized_params[:content_search])
    end
  end
end
