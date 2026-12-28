module ClaudeTools
  class CashFlow < Base
    tool_name "cash_flow"
    description "Cash flow for a date range: beginning and ending cash, the net change, and what drove it by " \
                "operating / investing / financing category (each account's effect on cash; positive = cash in)."
    input_schema(properties: {
      from: { type: "string", description: "YYYY-MM-DD, inclusive. Defaults to the first day of this year." },
      to: { type: "string", description: "YYYY-MM-DD, inclusive. Defaults to today." }
    })

    def self.run(args)
      from = date_arg(args[:from], default: Date.current.beginning_of_year, name: "from")
      to = date_arg(args[:to], default: Date.current, name: "to")
      raise ToolError, "from must not be after to" if from > to

      accounts = Account.non_cash.postable.to_a
      deltas = Ledger.sums(Account.non_cash.postable, Ledger::DEBIT_POSITIVE_SQL, from: from, upto: to)
      categories = %w[operating investing financing uncategorized].index_with do |category|
        rows = accounts.select { |a| (a.cash_flow_category || "uncategorized") == category }.filter_map do |account|
          effect = -deltas.fetch(account.id, 0.to_d)
          { id: account.id, name: account.name, type: account.account_type, cash_effect: money(effect) } unless effect.zero?
        end
        { accounts: rows.sort_by { |row| [ row[:type], row[:name] ] }, total: money(rows.sum(0.to_d) { |row| row[:cash_effect].to_d }) }
      end
      beginning = Ledger.balances(Account.cash, upto: from - 1.day).values.sum(0.to_d)
      ending = Ledger.balances(Account.cash, upto: to).values.sum(0.to_d)
      {
        from: from.iso8601, to: to.iso8601,
        beginning_cash: money(beginning), ending_cash: money(ending), net_change: money(ending - beginning),
        categories: categories
      }
    end
  end
end
