module ClaudeTools
  class IncomeStatement < Base
    tool_name "income_statement"
    description "Income and expense accounts for a date range (rolled up through children), total income, " \
                "total expense and net income."
    input_schema(properties: {
      from: { type: "string", description: "YYYY-MM-DD, inclusive. Defaults to the first day of this year." },
      to: { type: "string", description: "YYYY-MM-DD, inclusive. Defaults to today." },
      include_zero: { type: "boolean", description: "Show accounts with no activity. Default false." }
    })

    def self.run(args)
      from = date_arg(args[:from], default: Date.current.beginning_of_year, name: "from")
      to = date_arg(args[:to], default: Date.current, name: "to")
      raise ToolError, "from must not be after to" if from > to

      zero = args[:include_zero] == true
      sections = %w[income expense].index_with do |type|
        accounts = Account.where(account_type: type).to_a
        Ledger.report_rows(accounts, Ledger.balances(Account.where(account_type: type), from: from, upto: to), include_zero: zero)
      end
      total = ->(type) { sections[type].select { |row| row[:depth].zero? }.sum(0.to_d) { |row| row[:amount].to_d } }
      {
        from: from.iso8601, to: to.iso8601,
        income: sections["income"], expenses: sections["expense"],
        total_income: money(total.("income")), total_expenses: money(total.("expense")),
        net_income: money(total.("income") - total.("expense"))
      }
    end
  end
end
