class DocsController < ApplicationController
  before_action :set_doc, only: %i[show edit update destroy]

  include ApiAuthenticatable
  api_authenticate actions: [:upload]

  include ValidateableParams
  before_action :validate_params!, only: %i[index create]

  validateable_param field: :path, regex: %r{^((/[a-zA-Z0-9\-_]+)+|/)$}, required: false

  # GET /doc /docs.json
  def index
    @docs = @context.files
  end

  # GET /docs/new
  def new
    @doc = Doc.new
  end

  def search
    @context = Services::DocSearchContext.new(params, session, request)
    @docs = @context.files

    respond_to do |format|
      format.html { render :search_results, status: :created }
      format.json do
        render :search_results, status: :created, location: org_search_path(@context.org_id)
      end
    end
  end

  def delete_items
    deleter = Services::DocDeleter.new(@context).call!

    respond_to do |format|
      if deleter.errors.empty?
        format.html { render :index, status: :created, notice: "Metadata updated." }
        format.json { render :index, status: :created, location: docs_path }
      else
        format.html { render :index, status: :unprocessable_entity }
        format.json { render json: deleter.errors, status: :unprocessable_entity }
      end
    end
  end

  def add_metadata
    adder = Services::MetadataAdder.new(@context).call!

    respond_to do |format|
      if adder.errors.empty?
        format.html { render :index, status: :created, notice: "Metadata updated." }
        format.json { render :index, status: :created, location: docs_path }
      else
        format.html { render :index, status: :unprocessable_entity }
        format.json { render json: adder.errors, status: :unprocessable_entity }
      end
    end
  end

  def create_folder
    folder_creator = Services::FolderCreator.new(@context).call!

    respond_to do |format|
      if folder_creator.errors.empty?

        # update the folder path like this so users land inside the new
        # folder
        params[:path] = folder_creator.new_folder_path
        @context = Services::DocNavContext.new(params, session, request)

        format.html { render :index, status: :created, notice: "Folder successfully created." }
        format.json { render :index, status: :created, location: docs_path }
      else
        format.html { render :index, status: :unprocessable_entity }
        format.json { render json: folder_creator.errors, status: :unprocessable_entity }
      end
    end
  end

  # POST /docs or /docs.json
  def create
    doc_creator = Services::DocCreator.new(@context).call!

    respond_to do |format|
      if doc_creator.errors.empty?
        format.html do
          redirect_to org_docs_path(@context.org), notice: "Doc was successfully uploaded."
        end
        format.json { render :index, status: :created, location: docs_path }
      else
        format.html { render :index, status: :unprocessable_entity }
        format.json { render json: doc_creator.errors, status: :unprocessable_entity }
      end
    end
  end

  # PATCH/PUT /docs/1 or /docs/1.json
  def update
    if doc_params[:uploaded_files]
      if doc_params[:uploaded_files].content_type.eql?("application/pdf")
        @doc.manual_pdf_uploaded_at = Time.current
      end
      @doc.uploaded_files.attach(doc_params[:uploaded_files])
    end

    respond_to do |format|
      if @doc.update(doc_params.except(:uploaded_files))
        @doc.record_event!(:file_updated, actor: @context.current_user, record: @doc)
        format.html do
          redirect_to org_doc_path(@context.org, @doc), notice: "Doc was successfully updated."
        end
        format.json { render :show, status: :ok, location: @doc }
      else
        format.html { render :edit, status: :unprocessable_entity }
        format.json { render json: @doc.errors, status: :unprocessable_entity }
      end
    end
  end

  # DELETE /docs/1 or /docs/1.json
  def destroy
    @doc.destroy!

    respond_to do |format|
      format.html do
        redirect_to org_docs_path(@context.org), status: :see_other,
                                                 notice: "Doc was successfully destroyed."
      end
      format.json { head :no_content }
    end
  end

  def upload
    if params[:file].nil?
      render json: { error: "No file provided." }, status: :bad_request
      return
    end

    blob = ActiveStorage::Blob.create_and_upload!(
      io: params[:file],
      filename: params[:file].original_filename,
      content_type: params[:file].content_type,
    )

    if @context.params[:doc_info].is_a?(String)
      @context.params[:doc_info] =
        JSON.parse(@context.params[:doc_info])
    end
    @context.params[:doc_info][:ids] = blob.signed_id

    doc_creator = Services::DocCreator.new(@context).call!

    respond_to do |format|
      if doc_creator.errors.empty?
        format.json do
          render json: { message: "File uploaded successfully", signed_id: blob.signed_id },
                 status: :created
        end
      else
        ActiveStorage::Blob.delete(blob.id) # Clean up the blob if there are errors
        format.json { render json: { errors: doc_creator.errors }, status: :unprocessable_entity }
      end
    end
  rescue ActiveStorage::IntegrityError => e
    puts "Error uploading file: #{e.message}"
    render json: { error: "File upload failed: #{e.message}" }, status: :unprocessable_entity
  end

  private

  # Use callbacks to share common setup or constraints between actions.
  def set_doc
    @doc = Doc.find(params.expect(:id))
  end

  def doc_params
    params.require(:doc_info).permit(
      :name,
      :path,
      :broker_reference,
      :bl_number,
      :customer_id,
      :container_number,
      :uploaded_files,
    )
  end
end
