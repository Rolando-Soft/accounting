require "test_helper"

class BudgetAccountsControllerTest < ActionDispatch::IntegrationTest
  setup do
    sign_in_as users(:one)
    Current.workspace = users(:one).workspaces.order(:id).first
    @savings = Account.create!(name: "Rainy Day", account_type: :asset, cash_flow_category: :cash)
    @card = Account.create!(name: "Visa", account_type: :liability, cash_flow_category: :financing, budgeted: true)
    @expense = Account.create!(name: "Groceries", account_type: :expense, cash_flow_category: :operating)
  end

  test "lists income, expense, liability and asset accounts" do
    get budget_accounts_url
    assert_response :success
    assert_select "label", text: /Rainy Day/
    assert_select "label", text: /Visa/
    assert_select "label", text: /Groceries/
    assert_select "input#budgeted_#{@expense.id}[checked]"
    assert_select "input#budgeted_#{@card.id}[checked]"
    assert_select "input#budgeted_#{@savings.id}[checked]", count: 0
  end

  test "does not list equity accounts" do
    Account.create!(name: "Owner Equity", account_type: :equity, cash_flow_category: :financing)
    get budget_accounts_url
    assert_select "label", text: /Owner Equity/, count: 0
  end

  test "an expense account can be unticked" do
    patch budget_accounts_url, params: { budgeted_ids: [ "", @card.id.to_s ] }
    assert_not @expense.reload.budgeted?
    assert @card.reload.budgeted?
  end

  test "update sets and clears the flag" do
    patch budget_accounts_url, params: { budgeted_ids: [ "", @savings.id.to_s, @expense.id.to_s ] }
    assert_redirected_to budget_accounts_url
    assert @savings.reload.budgeted?
    assert_not @card.reload.budgeted?
  end

  test "unticking everything clears all flags" do
    patch budget_accounts_url, params: { budgeted_ids: [ "" ] }
    assert_not @card.reload.budgeted?
  end

  test "nav has a Budgets dropdown with both links" do
    get budgets_url
    assert_select "a[href='#{budgets_path}']", text: "Budget entry"
    assert_select "a[href='#{budget_accounts_path}']", text: "Budget accounts"
  end
end
