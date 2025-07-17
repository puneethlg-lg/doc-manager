class DocumentTypesController < ApplicationController
  before_action :set_document_type, only: %i[show edit update destroy]
  before_action :ensure_admin_user, except: %i[index show]

  def set_document_type
    @document_type = DocumentType.find(params[:id])
  end

  def index
    if params[:search].present?
      @document_types = DocumentType.where("name ILIKE ?",
                                           "%#{params[:search]}%").page(params[:page])
    else
      @document_types = DocumentType.page(params[:page])
    end
  end

  def new
    @document_type = DocumentType.new
  end

  def create
    @document_type = DocumentType.new(document_type_params)
    if @document_type.save
      redirect_to document_types_path, notice: "Document type was successfully created."
    else
      render :new
    end
  end

  def update
    if @document_type.update(document_type_params)
      redirect_to document_type_path(@document_type),
                  notice: "Document type was successfully updated."
    else
      render :edit
    end
  end

  def destroy
    @document_type.destroy
    respond_to do |format|
      format.html do
        redirect_to document_types_path, notice: "Document type was successfully deleted."
      end
    end
  end

  private

  def document_type_params
    params.require(:document_type).permit(:name)
  end
end
