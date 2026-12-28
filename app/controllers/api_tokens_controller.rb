# "Claude access": create and revoke the bearer tokens an MCP client uses to
# read one of the signed-in user's workspaces (see McpController).
class ApiTokensController < ApplicationController
  def index
    @tokens = Current.user.api_tokens.includes(:workspace).order(:created_at)
    @workspaces = Current.user.workspaces.order(:name)
    @new_token = Current.user.api_tokens.new(workspace: Current.workspace)
    @plain_token = flash[:plain_token]
  end

  def create
    workspace = Current.user.workspaces.find_by(id: params.dig(:api_token, :workspace_id))
    token = Current.user.api_tokens.new(name: params.dig(:api_token, :name).to_s.strip, workspace: workspace)
    if workspace && token.save
      flash[:plain_token] = token.plain_token
      redirect_to api_tokens_path
    else
      redirect_to api_tokens_path, alert: token.errors.full_messages.to_sentence.presence || "Choose a workspace."
    end
  end

  def destroy
    Current.user.api_tokens.find(params[:id]).destroy
    redirect_to api_tokens_path, notice: "Token revoked."
  end
end
