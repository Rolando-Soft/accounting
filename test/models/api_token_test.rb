require "test_helper"

class ApiTokenTest < ActiveSupport::TestCase
  setup do
    @user = users(:one)
    @workspace = @user.workspaces.order(:id).first
  end

  test "generates a prefixed token and stores only its digest" do
    token = @user.api_tokens.create!(name: "Desktop", workspace: @workspace)
    assert token.plain_token.start_with?("acct_")
    assert_equal ApiToken.digest(token.plain_token), token.token_digest
    assert_equal token.plain_token.last(4), token.last_four
    assert_nil ApiToken.find(token.id).plain_token
  end

  test "authenticate finds the token by its plain value only" do
    token = @user.api_tokens.create!(name: "Desktop", workspace: @workspace)
    assert_equal token, ApiToken.authenticate(token.plain_token)
    assert_nil ApiToken.authenticate("acct_wrong")
    assert_nil ApiToken.authenticate(nil)
  end

  test "a token cannot point at another user's workspace" do
    other = users(:two).workspaces.first
    assert_not @user.api_tokens.new(name: "Sneaky", workspace: other).valid?
  end

  test "authenticate fails if the workspace is no longer the user's" do
    token = @user.api_tokens.create!(name: "Desktop", workspace: @workspace)
    @workspace.update_column(:user_id, users(:two).id)
    assert_nil ApiToken.authenticate(token.plain_token)
  end
end
