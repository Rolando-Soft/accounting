module ClaudeTools
  class WorkspaceSummary < Base
    tool_name "workspace_summary"
    description "Start here. Names the workspace this token can read, today's date, how many accounts, " \
                "transactions and projects it holds, the date span of its transactions, and which budget years exist."
    input_schema(properties: {})

    def self.run(_args)
      dates = JournalTransaction.pluck(Arel.sql("MIN(date)"), Arel.sql("MAX(date)")).first
      {
        workspace: Current.workspace.name,
        today: Date.current.iso8601,
        accounts: Account.count,
        transactions: JournalTransaction.count,
        projects: Project.count,
        first_transaction_date: dates&.first,
        last_transaction_date: dates&.last,
        budget_years: Budget.order(:year).pluck(:year),
        notes: "Amounts are in the workspace's currency, rounded to cents. All tools are read-only."
      }
    end
  end
end
