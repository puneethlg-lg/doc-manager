module Services
  module CompoundIdParsing
    private

    def ids
      @ids ||= @context.sanitized_params[:ids]
    end

    def partitioned_ids
      @partitioned_ids ||= if ids.nil?
                             [nil, nil]
                           else
                             ids.split(",").partition do |id|
                               id.starts_with?("folder")
                             end
                           end
    end

    def folder_names
      @folder_names ||= partitioned_ids.first.map { |f| id_part(f) }
    end

    def file_ids
      @file_ids ||= partitioned_ids.last.map { |f| id_part(f) }
    end

    def id_part(id_type_combo)
      id_type_combo.split("_").last
    end

    def folder_where_clause
      clause = ""
      folder_names.each_with_index do |folder, index|
        clause += "path LIKE '#{folder}%'"
        clause += " OR " if index < (folder_names.size - 1)
      end

      clause
    end
  end
end
