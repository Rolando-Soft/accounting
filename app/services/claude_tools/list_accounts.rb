module ClaudeTools
  class ListAccounts < Base
    tool_name "list_accounts"
    description "The chart of accounts as a tree (parents first, children indented by depth). Each row has id, name, " \
                "type, cash flow category, whether it can hold entries (postable) and is active. Balance sheet " \
                "accounts (asset, liability, equity) also show their balance as of today, rolled up through children."
    input_schema(properties: {
      type: { type: "string", enum: Account.account_types.keys, description: "Only accounts of this type." },
      include_inactive: { type: "boolean", description: "Include accounts flagged inactive. Default true." }
    })

    def self.run(args)
      accounts = Account.all
      accounts = accounts.where(account_type: args[:type]) if args[:type].present?
      accounts = accounts.where(active: true) if args[:include_inactive] == false
      accounts = accounts.to_a
      balances = Ledger.rollup(accounts, Ledger.balances(Account.where(account_type: %w[asset liability equity]), upto: Date.current))
      postable_ids = Account.postable.pluck(:id).to_set
      rows = Ledger.tree(accounts).map do |row|
        account = row[:account]
        {
          id: account.id, name: account.name, depth: row[:depth], type: account.account_type,
          cash_flow_category: account.cash_flow_category, postable: postable_ids.include?(account.id),
          active: account.active,
          balance: (Ledger.money(balances[account.id]) if %w[asset liability equity].include?(account.account_type))
        }.compact
      end
      { accounts: rows }
    end
  end
end
