class PasswordChangesController < ApplicationController
  rate_limit to: 10, within: 3.minutes, only: :update, with: -> { redirect_to edit_password_change_path, alert: "Try again later." }

  def edit
  end

  # Changing your password signs you out everywhere, including the browser
  # making this request — a stolen or stale session shouldn't be able to
  # keep using the old credentials after a password change.
  def update
    unless Current.user.authenticate(params[:current_password])
      return redirect_to edit_password_change_path, alert: "Current password is incorrect."
    end

    if Current.user.update(params.permit(:password, :password_confirmation))
      Session.where(user: Current.user).delete_all
      cookies.delete(:session_id)
      redirect_to new_session_path, notice: "Password changed. Please sign in again."
    else
      redirect_to edit_password_change_path, alert: "New password and confirmation didn't match."
    end
  end
end
