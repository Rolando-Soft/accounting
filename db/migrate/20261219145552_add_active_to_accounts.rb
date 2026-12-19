class AddActiveToAccounts < ActiveRecord::Migration[8.0]
  def change
    add_column :accounts, :active, :boolean, null: false, default: true
  end
end
