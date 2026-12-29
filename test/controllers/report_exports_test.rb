require "test_helper"

class ReportExportsTest < ActionDispatch::IntegrationTest
  setup do
    @user = users(:one)
    sign_in_as @user
    Current.workspace = @user.workspaces.order(:id).first
    @checking = Account.create!(name: "Test Checking", account_type: :asset, cash_flow_category: :cash)
    @salary = Account.create!(name: "Test Salary", account_type: :income, cash_flow_category: :operating)
    @food = Account.create!(name: "Test Food", account_type: :expense, cash_flow_category: :operating, is_parent: true)
    @groceries = Account.create!(name: "Test Groceries", account_type: :expense, cash_flow_category: :operating, parent: @food)
    @dining = Account.create!(name: "Test Dining", account_type: :expense, cash_flow_category: :operating, parent: @food)
    @card = Account.create!(name: "Test Visa", account_type: :liability, cash_flow_category: :financing, budgeted: true)
    post_transaction(Date.current, "Employer", @checking, @salary, 5000)
    post_transaction(Date.current, "Market", @groceries, @checking, 120.50)
    post_transaction(Date.current, "Cafe", @dining, @checking, 30)
    post_transaction(Date.current, "Card payment", @card, @checking, 200)
    budget = Budget.create!(year: Date.current.year)
    budget.save_amounts(@groceries.id.to_s => { Date.current.month.to_s => "100" }, @card.id.to_s => { Date.current.month.to_s => "250" })
  end

  def post_transaction(date, payee, debit, credit, amount)
    JournalTransaction.create!(date: date, payee: payee, entries_attributes: [
      { account: debit, entry_type: "debit", amount: amount }, { account: credit, entry_type: "credit", amount: amount }
    ])
  end

  def export(path, **params)
    get "#{path}.xlsx", params: params
    assert_response :success
    assert_equal Mime[:xlsx].to_s, response.media_type
    assert_match(/attachment; filename=".+\.xlsx"/, response.headers["Content-Disposition"])
    XlsxReader.new(response.body)
  end

  test "income statement: numbers, parent and total formulas, net" do
    sheet = export("/reports/income_statement", range: "this_month")
    food = sheet.row_of("Test Food")
    groceries = sheet.row_of("Test Groceries")
    dining = sheet.row_of("Test Dining")
    assert_equal 150.5, sheet.value("B#{food}")
    assert_equal "SUM(B#{dining},B#{groceries})", sheet.formula("B#{food}")
    assert_equal 120.5, sheet.value("B#{groceries}")
    assert_nil sheet.formula("B#{groceries}")
    assert_equal "SUM(B#{groceries}:B#{groceries})", sheet.formula("C#{groceries}")
    assert_equal 120.5, sheet.value("C#{groceries}")

    total_expense = sheet.row_of("Total Expense")
    assert_equal 150.5, sheet.value("B#{total_expense}")
    assert_match(/\ASUM\(B\d+\)\z/, sheet.formula("B#{total_expense}"))
    net = sheet.row_of("Net Income")
    assert_equal 4849.5, sheet.value("B#{net}")
    assert_equal "B#{sheet.row_of('Total Income')}-B#{total_expense}", sheet.formula("B#{net}")
  end

  test "files are named after the report, range and workspace" do
    get "/reports/income_statement.xlsx", params: { range: "this_month" }
    month = Date.current.strftime("%Y-%m")
    assert_includes response.headers["Content-Disposition"], %(filename="income-statement_#{month}_to_#{month}_#{@user.workspaces.order(:id).first.name.parameterize}.xlsx")
    get "/reports/budget_vs_actual.xlsx", params: { range: "this_month" }
    assert_includes response.headers["Content-Disposition"], "budget-vs-actual_#{month}_to_#{month}_"
    get "/reports/budget_forecast.xlsx", params: { year: 2026 }
    assert_includes response.headers["Content-Disposition"], "budget-forecast_2026_"
  end

  test "hiding children keeps the parent as a plain number" do
    sheet = export("/reports/income_statement", range: "this_month", show_children: "0")
    food = sheet.row_of("Test Food")
    assert_nil sheet.row_of("Test Groceries")
    assert_equal 150.5, sheet.value("B#{food}")
    assert_nil sheet.formula("B#{food}")
  end

  test "hide zero balances drops empty accounts" do
    Account.create!(name: "Test Unused", account_type: :expense, cash_flow_category: :operating)
    assert_nil export("/reports/income_statement", range: "this_month").row_of("Test Unused")
    assert export("/reports/income_statement", range: "this_month", hide_zero_balances: "0").row_of("Test Unused")
  end

  test "balance sheet balances and says so with a formula" do
    sheet = export("/reports/balance_sheet")
    status = sheet.row_of("Status")
    assert_equal "Balanced", sheet.value("B#{status}")
    assert_match(/\AIF\(ROUND\(B\d+-B\d+,2\)=0,"Balanced"/, sheet.formula("B#{status}"))
    assert_equal sheet.value("B#{sheet.row_of('Total Assets')}"), sheet.value("B#{sheet.row_of('Liabilities + Equity')}")
    assert_equal 4649.5, sheet.value("B#{sheet.row_of('Test Checking')}")
  end

  test "cash flow reconciles" do
    sheet = export("/reports/cash_flow_statement", range: "this_month")
    assert_equal 4649.5, sheet.value("B#{sheet.row_of('Net Increase (Decrease) in Cash')}")
    assert_equal "Reconciled", sheet.value("B#{sheet.row_of('Status')}")
    ending = sheet.row_of("Cash at End of Period")
    assert_equal 4649.5, sheet.value("B#{ending}")
    assert_equal "B#{ending}", sheet.formula("C#{ending}")
    assert_equal "B#{sheet.row_of('Cash at Beginning of Period')}", sheet.formula("C#{sheet.row_of('Cash at Beginning of Period')}")
  end

  test "custom balance report totals the selected accounts" do
    sheet = export("/reports/custom_balance_report", account_ids: [ @checking.id, @food.id ])
    assert_equal 4649.5, sheet.value("B#{sheet.row_of('Total Assets')}")
    assert_equal 150.5, sheet.value("B#{sheet.row_of('Total Expenses')}")
    assert_nil sheet.row_of("Test Salary")
  end

  test "budget vs actual: variance and percent are formulas, unbudgeted activity shows a zero budget" do
    sheet = export("/reports/budget_vs_actual", range: "this_month")
    groceries = sheet.row_of("Test Groceries")
    assert_equal [ 100.0, 120.5, 20.5 ], %w[B C D].map { |col| sheet.value("#{col}#{groceries}") }
    assert_equal "C#{groceries}-B#{groceries}", sheet.formula("D#{groceries}")
    assert_equal 1.205, sheet.value("E#{groceries}")
    dining = sheet.row_of("Test Dining")
    assert_equal 0.0, sheet.value("B#{dining}")
    assert_equal "—", sheet.value("E#{dining}")
    visa = sheet.row_of("Test Visa")
    assert_equal [ 250.0, 200.0, -50.0 ], %w[B C D].map { |col| sheet.value("#{col}#{visa}") }
    left = sheet.row_of("Left after debt payments and savings")
    assert_match(/\AB#{sheet.row_of("Net (Income − Expense)")}-B\d+-B\d+\z/, sheet.formula("B#{left}"))
    assert_equal 5000 - 150.5 - 200, sheet.value("C#{left}")
  end

  test "budget progress and forecast export with their formulas" do
    progress = export("/reports/budget_progress", year: Date.current.year)
    groceries = progress.row_of("Test Groceries")
    assert_equal [ 100.0, 120.5, -20.5 ], %w[B C D].map { |col| progress.value("#{col}#{groceries}") }
    assert_equal "B#{groceries}-C#{groceries}", progress.formula("D#{groceries}")

    forecast = export("/reports/budget_forecast", year: Date.current.year)
    groceries = forecast.row_of("Test Groceries")
    # B budget, C to date, D still expected, E projected, F vs. budget
    assert_equal "E#{groceries}-C#{groceries}", forecast.formula("D#{groceries}")
    assert_equal "E#{groceries}-B#{groceries}", forecast.formula("F#{groceries}")
    assert_equal forecast.value("E#{groceries}") - forecast.value("B#{groceries}"), forecast.value("F#{groceries}")
  end

  test "an account named like a formula stays text" do
    Account.create!(name: "=HYPERLINK(1)", account_type: :expense, cash_flow_category: :operating)
    sheet = export("/reports/income_statement", range: "this_month", hide_zero_balances: "0")
    row = sheet.row_of("=HYPERLINK(1)")
    assert row
    assert_nil sheet.formula("A#{row}")
  end

  test "exports only the active workspace's data" do
    other = @user.workspaces.where.not(id: Current.workspace.id).first
    Current.workspace = other
    Account.create!(name: "Other Secret", account_type: :expense, cash_flow_category: :operating)
    sheet = export("/reports/income_statement", range: "this_month", hide_zero_balances: "0")
    assert_nil sheet.row_of("Other Secret")
  end

  test "each exportable report has an Export to Excel button that keeps the filters" do
    %w[income_statement balance_sheet cash_flow_statement custom_balance_report budget_vs_actual budget_progress budget_forecast].each do |report|
      get "/reports/#{report}", params: { hide_zero_balances: "0" }
      assert_response :success, report
      assert_select "a[href$='.xlsx?hide_zero_balances=0']", text: "Export to Excel", count: 1
    end
  end

  test "requires sign in" do
    delete session_url
    get "/reports/income_statement.xlsx"
    assert_response :redirect
  end
end
