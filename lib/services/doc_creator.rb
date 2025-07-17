require "zip"

module Services
  class DocCreator
    attr_reader :context, :errors

    def initialize(context)
      @context = context
      @doc = Doc.new(path: context.folder)
      @doc.user_id = context.current_user.id
      @doc.metadata = context.metadata.to_h
      @doc.orgs << context.org
      @doc.customer_id = context.customer_id
      @errors = []
    end

    def call!
      begin
        process_blob_ids
      rescue StandardError => e
        Rails.logger.error("Error: #{e.message}")
        Rails.logger.error(e.backtrace.join("\n"))
        errors.push e.message
      end
      self
    end

    private

    def process_blob_ids
      if blob_ids.size > 1
        zip_and_store_files
      else
        blob_ids.each do |signed_id|
          blob = blob(signed_id)
          result = nil
          doc = nil

          ActiveRecord::Base.transaction do
            doc = new_doc(blob)
            doc.manual_pdf_uploaded_at = Time.current if doc.has_pdf?
            result = doc.save
            doc.record_event!(:file_created, actor: @context.current_user, record: doc) if result
          end

          unless result
            errors.push "#{blob.filename} could not be created: #{doc.errors.to_a.join ','}"
          end
        end
      end
    end

    def new_doc(blob)
      @doc.name = blob.filename.to_s
      @doc.uploaded_files.attach(blob)
      @doc
    end

    def update_doc(doc, blob)
      doc.orgs << context.org unless doc.orgs.include?(context.org)
      # Update document attributes
      doc.metadata = context.metadata.to_h
      doc.broker_reference = context.broker_reference
      doc.customer_id = context.customer_id

      # Replace the file with the same filename, if it exists
      existing_file = doc.uploaded_files.find { |file| file.filename.to_s == blob.filename.to_s }
      existing_file&.purge

      # Attach the new blob
      doc.reload.uploaded_files.attach(blob)
      doc
    end

    def found_docs(blob)
      Doc.where(path: context.folder, name: blob.filename.to_s)
    end

    def blob(signed_id)
      ActiveStorage::Blob.find_signed(signed_id)
    end

    def blob_ids
      @blob_ids ||= context.sanitized_params[:ids].split(",")
    end

    def zip_and_store_files
      temp_zip_path = Rails.root.join("tmp", "upload_#{SecureRandom.hex}.zip")

      Zip::File.open(temp_zip_path, Zip::File::CREATE) do |zipfile|
        blob_ids.each do |signed_id|
          zipfile.get_output_stream(blob(signed_id).filename.to_s) do |f|
            f.write(blob(signed_id).download)
          end
        end
      end

      # attach the zip file
      zipname = if @doc.bl_number
                  "#{@doc.bl_number}_#{Time.now.to_i}.zip"
                else
                  "documents_#{Time.now.to_i}.zip"
                end
      @doc.name = zipname
      @doc.uploaded_files.attach(
        io: File.open(temp_zip_path),
        filename: zipname,
        content_type: "application/zip",
      )

      FileUtils.rm_f(temp_zip_path)

      @doc.save
    end
  end
end
