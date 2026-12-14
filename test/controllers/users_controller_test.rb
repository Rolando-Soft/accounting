require "test_helper"

class UsersControllerTest < ActionDispatch::IntegrationTest
  test "admin can see the users list" do
    sign_in_as users(:one)

    get users_url
    assert_response :success
  end

  test "non-admin is redirected away from the users list" do
    sign_in_as users(:two)

    get users_url
    assert_redirected_to root_url
  end

  test "admin can invite a new user with a workspace limit" do
    sign_in_as users(:one)

    assert_difference("User.count", 1) do
      post users_url, params: { user: { email_address: "new-person@example.com", workspace_limit: 1 } }
    end

    new_user = User.find_by(email_address: "new-person@example.com")
    assert_equal 1, new_user.workspace_limit
    assert_not new_user.admin?
    assert_equal 1, new_user.workspaces.count
    assert_redirected_to user_url(new_user)
  end

  test "non-admin cannot invite a new user" do
    sign_in_as users(:two)

    assert_no_difference("User.count") do
      post users_url, params: { user: { email_address: "new-person@example.com", workspace_limit: 1 } }
    end

    assert_redirected_to root_url
  end

  test "invite link page shows a password reset URL for the user" do
    sign_in_as users(:one)

    get user_url(users(:two))
    assert_response :success
    assert_match %r{/passwords/[^"\s]+/edit}, response.body
  end
end
