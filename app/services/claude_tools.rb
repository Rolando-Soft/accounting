require "mcp"

# The read-only tools Claude (via MCP) can call to study one workspace's
# books. See McpController for transport/auth.
module ClaudeTools
  TOOLS = [
    WorkspaceSummary, ListAccounts, BalanceSheet, IncomeStatement, CashFlow,
    AccountLedger, SearchTransactions, BudgetReport, Projects
  ].freeze

  INSTRUCTIONS = <<~TEXT.freeze
    Read-only access to one workspace of a personal double-entry accounting app. Call workspace_summary first
    for today's date and the data's date span. Use list_accounts to find account ids. Report tools
    (balance_sheet, income_statement, cash_flow, budget_report) return rolled-up figures; account_ledger and
    search_transactions return individual transactions. Income and expense balances only make sense over a date
    range. Never guess figures - call a tool.
  TEXT

  def self.server(workspace:)
    MCP::Server.new(name: "accounting", version: "1.0.0", instructions: INSTRUCTIONS,
                    tools: TOOLS, server_context: { workspace: workspace })
  end
end
