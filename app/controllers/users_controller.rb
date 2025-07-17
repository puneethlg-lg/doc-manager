class UsersController < ApplicationController
  before_action :set_user, only: %i[show edit update destroy]
  before_action :ensure_admin_user, except: %i[index show]

  def index
    @users = if params[:search].present?
               org.users.where("name ILIKE ?", "%#{params[:search]}%").page(params[:page])
             else
               org.users.page(params[:page])
             end
  end

  def new
    @user = org.users.new
    return unless params[:email].present?

    begin
      @vfi_track_user = VfiTrack::UserFetcher.find_user_by_email(params[:email])
      @user = org.users.new(
        name: @vfi_track_user&.dig("username"),
        vfi_track_id: @vfi_track_user&.dig("id"),
      )
    rescue StandardError => e
      @error_message = "Error fetching user from VFI Track: #{e.message}"
    end
  end

  def create
    @user = org.users.build(user_params)
    @user.admin = false if @user.admin.nil?
    if @user.save
      org.users << @user unless org.users.include?(@user)
      redirect_to org_users_url, notice: "User was successfully created."
    else
      render :new, status: :unprocessable_entity
    end
  end

  def edit; end

  def update
    if @user.update(user_params)
      redirect_to org_user_url(@org, @user), notice: "User was successfully updated."
    else
      render :edit
    end
  end

  def show; end

  def destroy
    @user = org.users.find(params[:id])
    @user.destroy
    respond_to do |format|
      format.html do
        redirect_to org_users_path(org), notice: "User was successfully deleted."
      end
    end
  end

  private

  def org
    @org ||= Org.find(params[:org_id])
  end

  def set_user
    @user = org.users.find(params[:id])
  end

  def user_params
    permitted_params = params.require(:user).permit(:name, :vfi_track_id)
    permitted_params.merge!(admin: params[:user][:admin]) if current_user&.admin?
    permitted_params
  end
end
