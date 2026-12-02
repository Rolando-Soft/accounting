class AddIsParentToAccounts < ActiveRecord::Migration[8.0]
  def change
    add_column :accounts, :is_parent, :boolean, default: false, null: false
  end
end
