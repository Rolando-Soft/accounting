module ClaudeTools
  class BudgetReport < Base
    tool_name "budget_report"
    description "Budget vs. actual for a year over a month range, per budgeted account: budget, actual, variance, the " \
                "full-year budget and a year-end projection (completed months at actual; current and later months at " \
                "the larger of actual and budget). Liability and savings lines are planned payments/deposits " \
                "(debits only). Accounts with activity but no budget show a $0 budget."
    input_schema(properties: {
      year: { type: "integer", description: "Defaults to the current year." },
      from_month: { type: "integer", description: "1-12. Default 1." },
      to_month: { type: "integer", description: "1-12. Default: this month for the current year, otherwise 12." }
    })

    def self.run(args)
      year = (args[:year] || Date.current.year).to_i
      raise ToolError, "year must be between 2000 and 2100" unless (2000..2100).cover?(year)

      default_to = year == Date.current.year ? Date.current.month : 12
      from_month = (args[:from_month] || 1).to_i.clamp(1, 12)
      to_month = (args[:to_month] || default_to).to_i.clamp(1, 12)
      raise ToolError, "from_month must not be after to_month" if from_month > to_month

      with_lines = BudgetLine.joins(:budget).distinct.pluck(:account_id)
      accounts = Account.where(account_type: Budget::BUDGETABLE_TYPES).postable
        .where("account_type IN (?) OR budgeted = ? OR id IN (?)", Account.account_types.values_at("income", "expense"), true, with_lines.presence || [ 0 ]).to_a
      plan = Hash.new { |hash, key| hash[key] = {} }
      BudgetLine.joins(:budget).where(budgets: { year: year }).where(account_id: accounts.map(&:id))
        .pluck(:account_id, :month, :amount).each { |id, month, amount| plan[id][month] = amount.to_d }
      actual = Hash.new { |hash, key| hash[key] = Hash.new(0.to_d) }
      Entry.joins(:account, :journal_transaction).where(account_id: accounts.map(&:id))
        .where(journal_transactions: { date: Date.new(year, 1, 1)..Date.new(year, 12, 31) })
        .group("entries.account_id", "CAST(strftime('%m', journal_transactions.date) AS INTEGER)")
        .sum(Arel.sql(Ledger::BUDGET_ACTUAL_SQL)).each { |(id, month), amount| actual[id][month] = amount.to_d }

      rows = accounts.filter_map do |account|
        planned = plan[account.id]
        spent = actual[account.id]
        range = from_month..to_month
        budget = range.sum(0.to_d) { |month| planned.fetch(month, 0.to_d) }
        done = range.sum(0.to_d) { |month| spent[month] }
        year_budget = planned.values.sum(0.to_d)
        next if budget.zero? && done.zero? && year_budget.zero? && spent.values.sum.zero?

        { id: account.id, name: account.name, type: account.account_type, budget: money(budget), actual: money(done),
          variance: money(done - budget), year_budget: money(year_budget),
          projected_year_end: money(project(planned, spent, year)) }
      end
      sections = Budget::BUDGETABLE_TYPES.filter_map do |type|
        group = rows.select { |row| row[:type] == type }.sort_by { |row| row[:name] }
        next if group.empty?

        { type: type, meaning: Budget::GRID_HEADINGS[type], accounts: group,
          totals: %i[budget actual variance year_budget projected_year_end].index_with { |key| money(group.sum(0.to_d) { |row| row[key].to_d }) } }
      end
      { year: year, from_month: from_month, to_month: to_month, budget_exists: Budget.exists?(year: year),
        note: "Over plan is bad for expense/liability/asset (outflow) lines and good for income lines.", sections: sections }
    end

    def self.project(planned, spent, year)
      today = Date.current
      (1..12).sum(0.to_d) do |month|
        relation = [ year, month ] <=> [ today.year, today.month ]
        relation.negative? ? spent[month] : [ spent[month], planned.fetch(month, 0.to_d) ].max
      end
    end
  end
end
