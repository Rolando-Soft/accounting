require "test_helper"

class WorkspaceTest < ActiveSupport::TestCase
  test "two different users can each use the same workspace name" do
    workspace = Workspace.new(name: workspaces(:two).name, user: users(:one))
    assert workspace.valid?
  end

  test "a user cannot reuse one of their own workspace names" do
    workspace = Workspace.new(name: workspaces(:one).name, user: workspaces(:one).user)
    assert_not workspace.valid?
  end

  test "cannot create a workspace once the user's limit is reached" do
    user = users(:two)
    assert_equal 1, user.workspaces.count
    assert_equal 1, user.workspace_limit

    workspace = Workspace.new(name: "Side Business", user: user)

    assert_not workspace.valid?
    assert_includes workspace.errors[:base].join, "limit"
  end

  test "a nil workspace_limit means unlimited" do
    user = users(:one)
    assert_nil user.workspace_limit

    workspace = Workspace.new(name: "Another One", user: user)

    assert workspace.valid?
  end

  test "cannot delete a user's last remaining workspace" do
    user = users(:two)
    workspace = user.workspaces.sole

    assert_not workspace.destroy
    assert_includes workspace.errors[:base].join, "last remaining workspace"
  end

  test "can delete a workspace that isn't the user's last" do
    assert_operator users(:one).workspaces.count, :>, 1

    assert workspaces(:three).destroy
  end
end
