# Model Context Protocol endpoint (Streamable HTTP, stateless, POST only):
# lets Claude read one workspace's data through ClaudeTools. Authenticated
# by an ApiToken bearer header instead of the browser session, so it
# deliberately doesn't inherit ApplicationController (no cookies, CSRF or
# browser check). Read-only: no tool writes anything.
class McpController < ActionController::API
  before_action :authenticate_token

  def create
    reply = ClaudeTools.server(workspace: @token.workspace).handle_json(request.raw_post)
    if reply.nil?
      head :accepted
    else
      render body: reply, content_type: "application/json"
    end
  end

  # GET would open a server-to-client event stream and DELETE ends a
  # session; this server is stateless, so neither applies.
  def unsupported
    response.set_header("Allow", "POST")
    head :method_not_allowed
  end

  private

  def authenticate_token
    plain = request.authorization.to_s[/\ABearer (.+)\z/, 1]
    @token = ApiToken.authenticate(plain)
    if @token
      @token.touch_last_used!
    else
      response.set_header("WWW-Authenticate", "Bearer")
      render json: { error: "Invalid or missing API token" }, status: :unauthorized
    end
  end
end
