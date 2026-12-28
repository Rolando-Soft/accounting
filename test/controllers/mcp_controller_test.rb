require "test_helper"

class McpControllerTest < ActionDispatch::IntegrationTest
  setup do
    @user = users(:one)
    @workspace = @user.workspaces.order(:id).first
    Current.workspace = @workspace
    @checking = Account.create!(name: "Test Checking", account_type: :asset, cash_flow_category: :cash)
    @salary = Account.create!(name: "Test Salary", account_type: :income, cash_flow_category: :operating)
    @food_parent = Account.create!(name: "Test Food", account_type: :expense, cash_flow_category: :operating, is_parent: true)
    @groceries = Account.create!(name: "Test Groceries", account_type: :expense, cash_flow_category: :operating, parent: @food_parent)
    post_transaction("2026-03-01", "Employer", @checking, @salary, 5000)
    post_transaction("2026-03-05", "Whole Foods", @groceries, @checking, 120.50)
    @token = @user.api_tokens.create!(name: "Test", workspace: @workspace)
  end

  def post_transaction(date, payee, debit, credit, amount)
    JournalTransaction.create!(date: date, payee: payee, entries_attributes: [
      { account: debit, entry_type: "debit", amount: amount }, { account: credit, entry_type: "credit", amount: amount }
    ])
  end

  def rpc(method, params = {}, token: @token.plain_token, id: 1)
    headers = { "Content-Type" => "application/json", "Accept" => "application/json, text/event-stream" }
    headers["Authorization"] = "Bearer #{token}" if token
    post mcp_url, params: { jsonrpc: "2.0", id: id, method: method, params: params }.to_json, headers: headers
  end

  def call_tool(name, arguments = {})
    rpc("tools/call", { name: name, arguments: arguments })
    assert_response :success
    result = response.parsed_body["result"]
    [ JSON.parse(result["content"].first["text"]), result ]
  rescue JSON::ParserError
    [ result["content"].first["text"], result ]
  end

  test "rejects a missing or wrong token" do
    rpc("tools/list", token: nil)
    assert_response :unauthorized
    rpc("tools/list", token: "acct_nope")
    assert_response :unauthorized
  end

  test "rejects GET and DELETE" do
    get mcp_url, headers: { "Authorization" => "Bearer #{@token.plain_token}" }
    assert_response :method_not_allowed
  end

  test "initialize and tools/list" do
    rpc("initialize", { protocolVersion: "2025-03-26", capabilities: {}, clientInfo: { name: "test", version: "1" } })
    assert_response :success
    assert_equal "accounting", response.parsed_body.dig("result", "serverInfo", "name")
    rpc("tools/list")
    names = response.parsed_body.dig("result", "tools").map { |tool| tool["name"] }
    assert_equal %w[account_ledger balance_sheet budget_report cash_flow income_statement list_accounts projects search_transactions workspace_summary], names.sort
  end

  test "every tool is marked read-only" do
    rpc("tools/list")
    response.parsed_body.dig("result", "tools").each do |tool|
      assert_equal true, tool.dig("annotations", "readOnlyHint"), tool["name"]
    end
  end

  test "a notification gets 202 with no body" do
    headers = { "Content-Type" => "application/json", "Authorization" => "Bearer #{@token.plain_token}" }
    post mcp_url, params: { jsonrpc: "2.0", method: "notifications/initialized" }.to_json, headers: headers
    assert_response :accepted
  end

  test "workspace_summary" do
    data, = call_tool("workspace_summary")
    assert_equal @workspace.name, data["workspace"]
    assert_equal 2, data["transactions"]
    assert_equal "2026-03-01", data["first_transaction_date"]
  end

  test "list_accounts shows the tree and balances" do
    data, = call_tool("list_accounts")
    rows = data["accounts"].index_by { |row| row["name"] }
    assert_equal 1, rows["Test Groceries"]["depth"]
    assert_equal false, rows["Test Food"]["postable"]
    assert_equal 4879.5, rows["Test Checking"]["balance"]
    assert_nil rows["Test Salary"]["balance"]
  end

  test "income_statement rolls children into parents" do
    data, = call_tool("income_statement", from: "2026-03-01", to: "2026-03-31")
    assert_equal 5000.0, data["total_income"]
    assert_equal 120.5, data["total_expenses"]
    assert_equal 4879.5, data["net_income"]
    assert_equal 120.5, data["expenses"].find { |row| row["name"] == "Test Food" }["amount"]
  end

  test "balance_sheet balances with current earnings" do
    data, = call_tool("balance_sheet", as_of: "2026-03-31")
    assert_equal data["total_assets"], (data["total_liabilities"] + data["total_equity"]).round(2)
    assert_equal 4879.5, data["current_earnings"]
  end

  test "cash_flow reconciles to the cash balances" do
    data, = call_tool("cash_flow", from: "2026-03-01", to: "2026-03-31")
    assert_equal 0.0, data["beginning_cash"]
    assert_equal 4879.5, data["ending_cash"]
    assert_equal 4879.5, data["net_change"]
    assert_equal 5000.0, data.dig("categories", "operating", "accounts").find { |row| row["name"] == "Test Salary" }["cash_effect"]
  end

  test "account_ledger gives a running balance and includes children of a parent" do
    data, = call_tool("account_ledger", account_id: @checking.id, from: "2026-03-01", to: "2026-03-31")
    assert_equal [ 5000.0, 4879.5 ], data["entries"].map { |row| row["balance"] }
    assert_equal "Test Salary", data["entries"].first["other_account"]
    parent, = call_tool("account_ledger", account_id: @food_parent.id, from: "2026-03-01", to: "2026-03-31")
    assert_equal 1, parent["entry_count"]
  end

  test "search_transactions by text and amount" do
    data, = call_tool("search_transactions", text: "whole")
    assert_equal 1, data["matched"]
    assert_equal "Whole Foods", data["transactions"].first["payee"]
    big, = call_tool("search_transactions", min_amount: 1000)
    assert_equal [ "Employer" ], big["transactions"].map { |t| t["payee"] }
  end

  test "budget_report compares plan and actual, unbudgeted accounts show zero budget" do
    budget = Budget.create!(year: 2026)
    budget.save_amounts(@groceries.id.to_s => { "3" => "100" })
    data, = call_tool("budget_report", year: 2026, from_month: 3, to_month: 3)
    expense = data["sections"].find { |section| section["type"] == "expense" }["accounts"].find { |row| row["name"] == "Test Groceries" }
    assert_equal [ 100.0, 120.5, 20.5 ], expense.values_at("budget", "actual", "variance")
    income = data["sections"].find { |section| section["type"] == "income" }["accounts"].find { |row| row["name"] == "Test Salary" }
    assert_equal [ 0.0, 5000.0 ], income.values_at("budget", "actual")
  end

  test "projects lists and reports profit and loss" do
    project = Project.create!(name: "Test Build")
    Entry.where(account: @groceries).update_all(project_id: project.id)
    list, = call_tool("projects")
    assert_equal [ "Test Build" ], list["projects"].map { |p| p["name"] }
    data, = call_tool("projects", project_id: project.id)
    assert_equal 120.5, data["total_expenses"]
    assert_equal(-120.5, data["net"])
  end

  test "bad input comes back as a tool error, not a crash" do
    text, result = call_tool("income_statement", from: "not-a-date")
    assert_equal true, result["isError"]
    assert_match(/from must be a date/, text)
    text, result = call_tool("account_ledger", account_id: 0)
    assert_equal true, result["isError"]
    assert_match(/No account/, text)
  end

  test "a token only ever reads its own workspace" do
    other_workspace = @user.workspaces.where.not(id: @workspace.id).first
    Current.workspace = other_workspace
    Account.create!(name: "Other Secret", account_type: :asset, cash_flow_category: :cash)
    data, = call_tool("list_accounts")
    assert_not_includes data["accounts"].map { |row| row["name"] }, "Other Secret"
    text, result = call_tool("account_ledger", account_id: Account.unscoped.find_by(name: "Other Secret").id)
    assert_equal true, result["isError"]
    assert_match(/No account/, text)
  end

  test "using a token updates last_used_at" do
    assert_nil @token.last_used_at
    rpc("tools/list")
    assert_not_nil @token.reload.last_used_at
  end

  test "tools never change data" do
    assert_no_difference [ "Entry.count", "JournalTransaction.unscoped.count", "Account.unscoped.count" ] do
      call_tool("workspace_summary")
      call_tool("search_transactions", text: "a")
    end
  end
end
