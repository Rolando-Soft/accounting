class AddBudgetedToAccounts < ActiveRecord::Migration[8.0]
  # Liability accounts were budgetable automatically before this flag
  # existed, so existing ones are switched on to keep their budgets intact.
  def up
    add_column :accounts, :budgeted, :boolean, default: false, null: false
    execute "UPDATE accounts SET budgeted = 1 WHERE account_type = 1" # liability
  end

  def down
    remove_column :accounts, :budgeted
  end
end
