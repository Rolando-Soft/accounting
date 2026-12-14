require "test_helper"

class PasswordChangesControllerTest < ActionDispatch::IntegrationTest
  test "rejects an incorrect current password, leaving sessions intact" do
    sign_in_as users(:one)

    assert_no_difference("Session.where(user: users(:one)).count") do
      put password_change_url, params: { current_password: "wrong", password: "newpassword123", password_confirmation: "newpassword123" }
    end

    assert_redirected_to edit_password_change_path
    assert_equal "Current password is incorrect.", flash[:alert]
    assert users(:one).reload.authenticate("password")
  end

  test "rejects a mismatched new password confirmation" do
    sign_in_as users(:one)

    put password_change_url, params: { current_password: "password", password: "newpassword123", password_confirmation: "nope" }

    assert_redirected_to edit_password_change_path
    assert users(:one).reload.authenticate("password")
  end

  test "changes the password and signs out every session for that user" do
    sign_in_as users(:one)
    other_session = users(:one).sessions.create!

    put password_change_url, params: { current_password: "password", password: "newpassword123", password_confirmation: "newpassword123" }

    assert_redirected_to new_session_path
    assert_equal "Password changed. Please sign in again.", flash[:notice]
    assert users(:one).reload.authenticate("newpassword123")
    assert_not Session.exists?(other_session.id)
    assert_equal 0, users(:one).sessions.count
  end

  test "does not touch another user's sessions" do
    sign_in_as users(:one)
    users(:two).sessions.create!

    put password_change_url, params: { current_password: "password", password: "newpassword123", password_confirmation: "newpassword123" }

    assert_equal 1, users(:two).sessions.count
  end
end
