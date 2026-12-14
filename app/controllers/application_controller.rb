class ApplicationController < ActionController::Base
  include Authentication
  # Only allow modern browsers supporting webp images, web push, badges, import maps, CSS nesting, and CSS :has.
  allow_browser versions: :modern

  before_action :set_current_workspace

  private
  def set_current_workspace
    return unless Current.user

    Current.workspace = Current.user.workspaces.find_by(id: session[:workspace_id]) || Current.user.workspaces.order(:id).first
    session[:workspace_id] = Current.workspace&.id
  end
end
