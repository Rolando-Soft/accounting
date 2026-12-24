class WorkspacesController < ApplicationController
  before_action :set_workspace, only: %i[edit update destroy delete_confirm]

  def index
    @workspaces = Current.user.workspaces.order(:name)
  end

  def new
    @workspace = Current.user.workspaces.new
  end

  def create
    @workspace = Current.user.workspaces.new(workspace_params)
    if @workspace.save
      redirect_to workspaces_path, notice: "Workspace was successfully created."
    else
      render :new, status: :unprocessable_entity
    end
  end

  def edit
  end

  def update
    if @workspace.update(workspace_params)
      redirect_to workspaces_path, notice: "Workspace was successfully updated."
    else
      render :edit, status: :unprocessable_entity
    end
  end

  # The confirmation page (not the destroy action) is what shows what will
  # be deleted; destroy itself just requires the typed name to match.
  def destroy
    if params[:confirmation_name] != @workspace.name
      return redirect_to workspaces_path, alert: "Workspace name didn't match — nothing was deleted."
    end

    name = @workspace.name
    @workspace.destroy_everything!
    redirect_to workspaces_path, notice: "Workspace \"#{name}\" and all its data were deleted."
  rescue ActiveRecord::RecordNotDestroyed => e
    redirect_to workspaces_path, alert: e.record.errors.full_messages.to_sentence
  end

  def delete_confirm
  end

  def switch
    workspace = Current.user.workspaces.find(params[:id])
    session[:workspace_id] = workspace.id
    redirect_to after_switch_location, notice: "Switched to #{workspace.name}."
  end

  private
  # Back to the page the switch was made from — unless that page was a
  # single record (/budgets/1/edit, /journal_transactions/5/edit, ...). Ids
  # are per-workspace data, so the same URL in the newly active workspace
  # would be a 404; fall back to that record type's list instead.
  def after_switch_location
    referer = url_from(request.referer)
    return root_path unless referer

    path = URI.parse(referer).path
    collection = path.sub(%r{/\d+(/.*)?\z}, "")
    return referer if collection == path

    collection.presence || root_path
  rescue URI::InvalidURIError
    root_path
  end

  def set_workspace
    @workspace = Current.user.workspaces.find(params[:id])
  end

  def workspace_params
    params.expect(workspace: [ :name ])
  end
end
