# One screen to choose which accounts a budget can hold lines for
# (Account#budgeted): income, expense, liability and asset leaf accounts.
# Equity accounts aren't budgetable, so they aren't listed.
class BudgetAccountsController < ApplicationController
  TYPES = Budget::BUDGETABLE_TYPES
  HEADINGS = {
    "income" => "Income",
    "expense" => "Expenses",
    "liability" => "Liabilities — debt payments",
    "asset" => "Assets — savings & transfers"
  }.freeze

  def index
    leaves = Account.postable.where(account_type: TYPES).to_a
    @rows = TYPES.index_with { |type| Budget.tree_rows(type, leaves) }
    @line_counts = BudgetLine.where(account_id: leaves.map(&:id)).group(:account_id).count
  end

  def update
    ids = Array(params[:budgeted_ids]).reject(&:blank?).map(&:to_i)
    scope = Account.postable.where(account_type: TYPES)
    scope.where(id: ids).update_all(budgeted: true)
    scope.where.not(id: ids).update_all(budgeted: false)
    redirect_to budget_accounts_path, notice: "Budget accounts saved."
  end
end
