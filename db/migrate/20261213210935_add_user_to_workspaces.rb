class AddUserToWorkspaces < ActiveRecord::Migration[8.0]
  def up
    add_reference :workspaces, :user, foreign_key: true

    # Every workspace that exists before this migration predates per-user
    # ownership, so it belongs to whichever user is the (sole, at this point)
    # admin account.
    admin_id = select_value("SELECT id FROM users WHERE admin = 1 ORDER BY id LIMIT 1")
    execute "UPDATE workspaces SET user_id = #{admin_id}" if admin_id

    change_column_null :workspaces, :user_id, false

    remove_index :workspaces, :name
    add_index :workspaces, [ :user_id, :name ], unique: true
  end

  def down
    remove_index :workspaces, [ :user_id, :name ]
    add_index :workspaces, :name, unique: true
    remove_reference :workspaces, :user, foreign_key: true
  end
end
