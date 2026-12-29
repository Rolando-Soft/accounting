require "test_helper"

class BudgetTest < ActiveSupport::TestCase
  setup do
    @expense = Account.create!(name: "Groceries", account_type: :expense, cash_flow_category: :operating)
    @card = Account.create!(name: "Visa", account_type: :liability, cash_flow_category: :financing, budgeted: true)
    @asset = Account.create!(name: "Test Checking", account_type: :asset, cash_flow_category: :cash)
    @budget = Budget.create!(year: 2026)
  end

  test "one budget per workspace per year" do
    assert_not Budget.new(year: 2026).valid?
    assert Budget.new(year: 2027).valid?
  end

  test "save_amounts creates, updates and removes lines" do
    assert @budget.save_amounts(@expense.id.to_s => { "1" => "1,200.00", "2" => "300" })
    assert_equal 2, @budget.lines.count
    assert_equal 1200, @budget.lines.find_by(month: 1).amount

    @budget.save_amounts(@expense.id.to_s => { "1" => "", "2" => "350" })
    assert_equal [ 2 ], @budget.lines.reload.pluck(:month)
    assert_equal 350, @budget.lines.first.amount
  end

  test "only opted-in asset and liability accounts can be budgeted" do
    unflagged = Account.create!(name: "Car Loan", account_type: :liability, cash_flow_category: :financing)
    assert @budget.save_amounts(@card.id.to_s => { "3" => "200" }, @asset.id.to_s => { "3" => "50" }, unflagged.id.to_s => { "3" => "75" })
    assert_equal [ @card.id ], @budget.lines.pluck(:account_id)

    @asset.update!(budgeted: true)
    @budget.save_amounts(@asset.id.to_s => { "3" => "50" })
    assert_equal [ @asset.id, @card.id ].sort, @budget.lines.reload.pluck(:account_id).sort
  end

  test "budgeted can't be set on equity accounts" do
    assert_not Account.new(name: "X", account_type: :equity, cash_flow_category: :financing, budgeted: true).valid?
  end

  test "new income and expense accounts start budgeted, assets and liabilities don't" do
    assert Account.create!(name: "Rent", account_type: :expense, cash_flow_category: :operating).budgeted?
    assert Account.create!(name: "Bonus", account_type: :income, cash_flow_category: :operating).budgeted?
    assert_not Account.create!(name: "Car Loan", account_type: :liability, cash_flow_category: :financing).budgeted?
    assert_not @asset.budgeted?
  end

  test "an unticked expense account can't take amounts and drops out of the grid" do
    @expense.update!(budgeted: false)
    assert_not_includes @budget.accounts_for_grid, @expense
    @budget.save_amounts(@expense.id.to_s => { "1" => "100" })
    assert_equal 0, @budget.lines.count
  end

  test "an account unticked after budgeting keeps its lines and stays in the grid" do
    @asset.update!(budgeted: true)
    @budget.save_amounts(@asset.id.to_s => { "1" => "100" })
    @asset.update!(budgeted: false)
    assert_includes @budget.accounts_for_grid, @asset
    assert @budget.save_amounts(@asset.id.to_s => { "1" => "150" })
    assert_equal 150, @budget.lines.find_by(account: @asset).amount
  end

  test "a savings deposit counts but a withdrawal does not" do
    @asset.update!(budgeted: true)
    deposit = JournalTransaction.create!(date: Date.current, entries_attributes: [
      { account: @asset, amount: 60, entry_type: "debit" }, { account: @expense, amount: 60, entry_type: "credit" }
    ])
    withdrawal = JournalTransaction.create!(date: Date.current, entries_attributes: [
      { account: @asset, amount: 25, entry_type: "credit" }, { account: @expense, amount: 25, entry_type: "debit" }
    ])
    assert_equal 60, Budget.actual_amount(deposit.entries.find_by(account: @asset))
    assert_equal 0, Budget.actual_amount(withdrawal.entries.find_by(account: @asset))
  end

  test "a parent account cannot carry a line" do
    child = Account.create!(name: "Produce", account_type: :expense, cash_flow_category: :operating, parent: Account.create!(name: "Food", account_type: :expense, cash_flow_category: :operating, is_parent: true))
    assert_not BudgetLine.new(budget: @budget, account: child.parent, month: 1, amount: 5).valid?
    assert BudgetLine.new(budget: @budget, account: child, month: 1, amount: 5).valid?
  end

  test "copy_lines_from carries amounts into a new year" do
    @budget.save_amounts(@expense.id.to_s => { "1" => "100", "12" => "250" })
    next_year = Budget.create!(year: 2027)
    next_year.copy_lines_from(@budget)
    assert_equal({ 1 => 100, 12 => 250 }, next_year.lines.pluck(:month, :amount).to_h)
  end

  test "actual amount counts only payments for a liability" do
    transaction = JournalTransaction.create!(date: Date.current, entries_attributes: [
      { account: @card, amount: 80, entry_type: "debit" }, { account: @asset, amount: 80, entry_type: "credit" }
    ])
    charge = JournalTransaction.create!(date: Date.current, entries_attributes: [
      { account: @expense, amount: 30, entry_type: "debit" }, { account: @card, amount: 30, entry_type: "credit" }
    ])
    payment_entry = transaction.entries.find_by(account: @card)
    charge_entry = charge.entries.find_by(account: @card)
    assert_equal 80, Budget.actual_amount(payment_entry)
    assert_equal 0, Budget.actual_amount(charge_entry)
    assert_equal 30, Budget.actual_amount(charge.entries.find_by(account: @expense))
  end
end
