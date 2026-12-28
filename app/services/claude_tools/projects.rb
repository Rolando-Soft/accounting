module ClaudeTools
  class Projects < Base
    tool_name "projects"
    description "List projects (cross-cutting tags on entries), or with project_id, that project's profit and loss: " \
                "its income and expense entries by account for a date range, total income, total expense and net."
    input_schema(properties: {
      project_id: { type: "integer", description: "Omit to list all projects." },
      from: { type: "string", description: "YYYY-MM-DD, inclusive. Default: no lower bound." },
      to: { type: "string", description: "YYYY-MM-DD, inclusive. Default: no upper bound." }
    })

    def self.run(args)
      return { projects: Project.order(:name).map { |p| { id: p.id, name: p.name, code: p.code, status: p.status } } } if args[:project_id].blank?

      project = Project.find_by(id: args[:project_id]) or raise ToolError, "No project with id #{args[:project_id]} in this workspace"
      from = date_arg(args[:from], name: "from")
      to = date_arg(args[:to], name: "to")
      entries = Entry.profit_and_loss.joins(:journal_transaction).where(project_id: project.id)
      entries = entries.where(journal_transactions: { date: from.. }) if from
      entries = entries.where(journal_transactions: { date: ..to }) if to
      by_account = entries.group("entries.account_id").sum(Arel.sql(Ledger::SIGNED_SQL))
      accounts = Account.where(id: by_account.keys).index_by(&:id)
      rows = by_account.map do |id, amount|
        { id: id, name: accounts[id].name, type: accounts[id].account_type, amount: money(amount) }
      end.sort_by { |row| [ row[:type], row[:name] ] }
      income = rows.select { |row| row[:type] == "income" }.sum(0.to_d) { |row| row[:amount].to_d }
      expense = rows.select { |row| row[:type] == "expense" }.sum(0.to_d) { |row| row[:amount].to_d }
      { project: { id: project.id, name: project.name, code: project.code }, from: from&.iso8601, to: to&.iso8601,
        accounts: rows, total_income: money(income), total_expenses: money(expense), net: money(income - expense) }
    end
  end
end
