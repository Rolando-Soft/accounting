class AddAdminAndWorkspaceLimitToUsers < ActiveRecord::Migration[8.0]
  def up
    add_column :users, :admin, :boolean, null: false, default: false
    add_column :users, :workspace_limit, :integer

    # The only user(s) that exist before this migration predate multi-user
    # support entirely, so they're the original account(s) and become admins
    # with no workspace cap.
    execute "UPDATE users SET admin = 1"
  end

  def down
    remove_column :users, :workspace_limit
    remove_column :users, :admin
  end
end
