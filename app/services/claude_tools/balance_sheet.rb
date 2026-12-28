module ClaudeTools
  class BalanceSheet < Base
    tool_name "balance_sheet"
    description "Assets, liabilities and equity as of a date, each account rolled up through its children, plus " \
                "current earnings (all income minus all expense to that date) so assets = liabilities + equity."
    input_schema(properties: {
      as_of: { type: "string", description: "YYYY-MM-DD. Defaults to today." },
      include_zero: { type: "boolean", description: "Show accounts with a zero balance. Default false." }
    })

    def self.run(args)
      as_of = date_arg(args[:as_of], default: Date.current, name: "as_of")
      zero = args[:include_zero] == true
      sections = %w[asset liability equity].index_with do |type|
        accounts = Account.where(account_type: type).to_a
        Ledger.report_rows(accounts, Ledger.balances(Account.where(account_type: type), upto: as_of), include_zero: zero)
      end
      earnings = %w[income expense].index_with do |type|
        Ledger.balances(Account.where(account_type: type), upto: as_of).values.sum(0.to_d)
      end
      current_earnings = earnings["income"] - earnings["expense"]
      total = ->(type) { sections[type].select { |row| row[:depth].zero? }.sum(0.to_d) { |row| row[:amount].to_d } }
      {
        as_of: as_of.iso8601,
        assets: sections["asset"], liabilities: sections["liability"], equity: sections["equity"],
        current_earnings: money(current_earnings),
        total_assets: money(total.("asset")),
        total_liabilities: money(total.("liability")),
        total_equity: money(total.("equity") + current_earnings)
      }
    end
  end
end
