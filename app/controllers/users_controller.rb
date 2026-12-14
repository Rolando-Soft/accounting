class UsersController < ApplicationController
  before_action :require_admin
  before_action :set_user, only: %i[ show edit update ]

  def index
    @users = User.order(:email_address)
  end

  def new
    @user = User.new(workspace_limit: 1)
  end

  # The new user's password is a random value the admin never sees — they
  # share the invite link from #show instead, which lets the user set their
  # own password via the existing PasswordsController reset-token flow.
  def create
    @user = User.new(user_params)
    @user.password = @user.password_confirmation = SecureRandom.hex(32)

    if @user.save
      redirect_to user_path(@user), notice: "User created. Share the invite link below so they can set their password."
    else
      render :new, status: :unprocessable_entity
    end
  end

  def show
  end

  def edit
  end

  def update
    if @user.update(user_params)
      redirect_to users_path, notice: "User was successfully updated."
    else
      render :edit, status: :unprocessable_entity
    end
  end

  private
  def require_admin
    redirect_to root_path, alert: "You don't have access to that." unless Current.user.admin?
  end

  def set_user
    @user = User.find(params[:id])
  end

  def user_params
    params.expect(user: [ :email_address, :workspace_limit ])
  end
end
