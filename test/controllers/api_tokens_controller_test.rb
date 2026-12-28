require "test_helper"

class ApiTokensControllerTest < ActionDispatch::IntegrationTest
  setup do
    @user = users(:one)
    sign_in_as @user
    @workspace = @user.workspaces.order(:id).first
  end

  test "requires sign in" do
    delete session_url
    get api_tokens_url
    assert_response :redirect
  end

  test "creating a token shows the plain value once" do
    assert_difference -> { @user.api_tokens.count }, 1 do
      post api_tokens_url, params: { api_token: { name: "Desktop", workspace_id: @workspace.id } }
    end
    follow_redirect!
    token = @user.api_tokens.last
    assert_select "code", text: /acct_/
    get api_tokens_url
    assert_select "code", text: /acct_/, count: 0
    assert_select "td", text: token.last_four
  end

  test "cannot create a token for someone else's workspace" do
    assert_no_difference "ApiToken.count" do
      post api_tokens_url, params: { api_token: { name: "Sneaky", workspace_id: users(:two).workspaces.first.id } }
    end
    assert_redirected_to api_tokens_url
  end

  test "revoking deletes the token, and only one's own" do
    mine = @user.api_tokens.create!(name: "Mine", workspace: @workspace)
    theirs = users(:two).api_tokens.create!(name: "Theirs", workspace: users(:two).workspaces.first)
    delete api_token_url(mine)
    assert_not ApiToken.exists?(mine.id)
    delete api_token_url(theirs)
    assert_response :not_found
    assert ApiToken.exists?(theirs.id)
  end

  test "user menu links to Claude access" do
    get api_tokens_url
    assert_select "a[href='#{api_tokens_path}']", text: "Claude access"
  end
end
