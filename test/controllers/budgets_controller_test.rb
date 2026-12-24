require "test_helper"

class BudgetsControllerTest < ActionDispatch::IntegrationTest
  setup do
    sign_in_as users(:one)
    Current.workspace = users(:one).workspaces.order(:id).first
    @expense = Account.create!(name: "Groceries", account_type: :expense, cash_flow_category: :operating)
    @income = Account.create!(name: "Salary", account_type: :income, cash_flow_category: :operating)
    @card = Account.create!(name: "Visa", account_type: :liability, cash_flow_category: :financing, budgeted: true)
    @cash = Account.create!(name: "Checking", account_type: :asset, cash_flow_category: :cash)
    @budget = Budget.create!(year: Date.current.year)
    @budget.save_amounts(@expense.id.to_s => { "1" => "100" }, @income.id.to_s => { "1" => "1000" }, @card.id.to_s => { "1" => "50" })
    post_transaction(@expense, @cash, 130)
    post_transaction(@card, @cash, 50)
  end

  def post_transaction(debit, credit, amount)
    JournalTransaction.create!(date: Date.new(Date.current.year, 1, 15), entries_attributes: [
      { account: debit, amount: amount, entry_type: "debit" }, { account: credit, amount: amount, entry_type: "credit" }
    ])
  end

  test "index, new and edit render" do
    get budgets_url
    assert_response :success
    get new_budget_url(year: Date.current.year + 1)
    assert_response :success
    get edit_budget_url(@budget)
    assert_response :success
    assert_select "input[name='amounts[#{@card.id}][1]']"
    assert_select "input[name='amounts[#{@cash.id}][1]']", count: 0
    assert_select "[data-kind='net'][data-month='total']"
    assert_select "input[data-budget-type='liability'][data-budget-month='1']"
  end

  test "edit nests child accounts under their parent" do
    parent = Account.create!(name: "Home", account_type: :expense, cash_flow_category: :operating, is_parent: true)
    Account.create!(name: "Rent", account_type: :expense, cash_flow_category: :operating, parent: parent)
    get edit_budget_url(@budget)
    html = response.body
    assert_operator html.index(">Home<"), :<, html.index("Rent")
    assert_select "input[aria-label='Rent January']"
    assert_select "input[aria-label='Home January']", count: 0
  end

  test "new for an existing year goes to its grid" do
    get new_budget_url(year: @budget.year)
    assert_redirected_to edit_budget_url(@budget)
  end

  test "create can carry the previous year over" do
    assert_difference "Budget.count", 1 do
      post budgets_url, params: { budget: { year: @budget.year + 1 }, carry_over: "1" }
    end
    assert_equal 3, Budget.find_by(year: @budget.year + 1).lines.count
  end

  test "update saves the grid" do
    patch budget_url(@budget), params: { amounts: { @expense.id => { "2" => "75.50" } } }
    assert_redirected_to edit_budget_url(@budget)
    assert_equal 75.5, @budget.lines.find_by(account: @expense, month: 2).amount
  end

  test "destroy removes the budget and its lines" do
    assert_difference [ "Budget.count" ], -1 do
      delete budget_url(@budget)
    end
    assert_equal 0, BudgetLine.where(budget_id: @budget.id).count
  end

  test "budget vs actual shows unbudgeted activity with a zero budget" do
    other = Account.create!(name: "Fuel", account_type: :expense, cash_flow_category: :operating)
    post_transaction(other, @cash, 20)
    get budget_vs_actual_url(range: "year_to_date")
    assert_response :success
    assert_select "td", text: "Fuel"
    assert_select "td", text: "Groceries"
    assert_select "td", text: "+$30.00"
  end

  test "paying a liability more than planned is unfavorable (red), like overspending" do
    post_transaction(@card, @cash, 100) # Visa budget 50 in Jan, paid 150 total
    get budget_vs_actual_url(range: "year_to_date")
    assert_select "td.text-red-600", text: "+$100.00"
  end

  test "a ticked savings account gets a grid section and report section; unticked assets stay out" do
    savings = Account.create!(name: "Rainy Day", account_type: :asset, cash_flow_category: :cash, budgeted: true)
    @budget.save_amounts(savings.id.to_s => { "1" => "200" })
    JournalTransaction.create!(date: Date.new(Date.current.year, 1, 20), entries_attributes: [
      { account: savings, amount: 250, entry_type: "debit" }, { account: @cash, amount: 250, entry_type: "credit" }
    ])
    get edit_budget_url(@budget)
    assert_select "input[name='amounts[#{savings.id}][1]']"
    assert_select "th", text: /Savings & transfers/
    assert_select "[data-kind='asset'][data-month='total']"
    get budget_vs_actual_url(range: "year_to_date")
    assert_select "th", text: "Savings & transfers"
    assert_select "td", text: "Rainy Day"
    assert_select "td", text: "Checking", count: 0
    assert_select "td", text: "Left after debt payments and savings"
  end

  test "progress and forecast render" do
    get budget_progress_url
    assert_response :success
    get budget_forecast_url
    assert_response :success
    assert_select "td", text: "Visa"
  end

  test "forecast projects the larger of actual and budget for the current month" do
    travel_to Date.new(Date.current.year, 1, 20) do
      get budget_forecast_url
      assert_response :success
      # Groceries: budget 100 in Jan, actual 130 => projected 130
      assert_select "tr", text: /Groceries\s+\$100\.00\s+\$130\.00\s+\$0\.00\s+\$130\.00/
    end
  end
end
