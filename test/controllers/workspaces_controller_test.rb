require "test_helper"

class WorkspacesControllerTest < ActionDispatch::IntegrationTest
  test "only lists the signed-in user's own workspaces" do
    sign_in_as users(:one)

    get workspaces_url
    assert_response :success
    assert_match workspaces(:one).name, response.body
    assert_no_match workspaces(:two).name, response.body
  end

  test "cannot switch into a workspace owned by another user" do
    sign_in_as users(:two)

    post switch_workspace_path(workspaces(:one))
    assert_response :not_found
  end

  test "cannot edit a workspace owned by another user" do
    sign_in_as users(:two)

    get edit_workspace_path(workspaces(:one))
    assert_response :not_found
  end

  test "refuses to create a workspace past the user's limit" do
    sign_in_as users(:two)

    assert_no_difference("Workspace.count") do
      post workspaces_url, params: { workspace: { name: "Side Business" } }
    end

    assert_response :unprocessable_entity
  end

  test "creates a workspace when under the limit" do
    sign_in_as users(:one)

    assert_difference("Workspace.count", 1) do
      post workspaces_url, params: { workspace: { name: "Brand New" } }
    end

    assert_redirected_to workspaces_url
  end
end
