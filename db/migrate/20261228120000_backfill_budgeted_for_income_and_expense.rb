# Income and expense accounts used to be budgetable automatically; the Budget
# accounts screen now lets you choose among every account type. Tick all
# existing income/expense accounts so nothing disappears from the budget grid.
class BackfillBudgetedForIncomeAndExpense < ActiveRecord::Migration[8.0]
  # income = 2, expense = 3 (Account.account_types)
  def up
    execute "UPDATE accounts SET budgeted = 1 WHERE account_type IN (2, 3)"
  end

  def down
    execute "UPDATE accounts SET budgeted = 0 WHERE account_type IN (2, 3)"
  end
end
