# Read-only accounting queries the MCP tools share. Everything runs inside
# the workspace set on Current (the token's), through the same default
# scopes as the web app, and returns plain numbers/hashes. The signed-amount
# convention matches Entry#signed_amount: an entry on an account's normal
# side adds to its balance, the other side subtracts.
module ClaudeTools
  module Ledger
    module_function

    # Debit (0) is the normal side for asset (0) and expense (3); credit (1)
    # for liability, income and equity — Account::NORMAL_BALANCE in SQL.
    SIGNED_SQL = "CASE WHEN entries.entry_type = (CASE WHEN accounts.account_type IN (0, 3) THEN 0 ELSE 1 END) " \
                 "THEN entries.amount ELSE -entries.amount END".freeze
    # Debit-positive, for the cash flow identity.
    DEBIT_POSITIVE_SQL = "CASE WHEN entries.entry_type = 0 THEN entries.amount ELSE -entries.amount END".freeze
    # What a budget line is measured against (see Budget.actual_amount).
    BUDGET_ACTUAL_SQL = "CASE WHEN accounts.account_type IN (0, 1) " \
                        "THEN (CASE WHEN entries.entry_type = 0 THEN entries.amount ELSE 0 END) " \
                        "ELSE (#{SIGNED_SQL}) END".freeze

    def money(value)
      value.to_d.round(2).to_f
    end

    # { account_id => sum of expression } over entries in [from, upto].
    def sums(accounts, expression, upto:, from: nil, extra: nil)
      scope = Entry.joins(:account, :journal_transaction)
        .where(account_id: accounts.select(:id))
        .where(journal_transactions: { date: (from || Date.new(1900, 1, 1))..upto })
      scope = extra.call(scope) if extra
      scope.group("entries.account_id").sum(Arel.sql(expression)).transform_values(&:to_d)
    end

    def balances(accounts, upto:, from: nil)
      sums(accounts, SIGNED_SQL, upto: upto, from: from)
    end

    # Every account's own balance plus its descendants'.
    def rollup(accounts, own)
      children = accounts.group_by(&:parent_id)
      totals = {}
      compute = lambda do |account|
        totals[account.id] ||= own.fetch(account.id, 0.to_d) + children.fetch(account.id, []).sum(0.to_d) { |child| compute.call(child) }
      end
      accounts.each { |account| compute.call(account) }
      totals
    end

    # Accounts of the given types flattened parent-first, alphabetical per
    # level, as [{ account:, depth: }].
    def tree(accounts)
      children = accounts.group_by(&:parent_id)
      ids = accounts.map(&:id).to_set
      roots = accounts.select { |account| account.parent_id.nil? || !ids.include?(account.parent_id) }
      walk = lambda do |level, depth|
        level.sort_by(&:name).flat_map do |account|
          [ { account: account, depth: depth } ] + walk.call(children.fetch(account.id, []), depth + 1)
        end
      end
      walk.call(roots, 0)
    end

    def descendant_ids(account)
      all = Account.all.to_a.group_by(&:parent_id)
      ids = []
      queue = [ account ]
      until queue.empty?
        current = queue.shift
        ids << current.id
        queue.concat(all.fetch(current.id, []))
      end
      ids
    end

    # [{ id:, name:, depth:, balance: }] for the accounts, rolled up, with
    # zero rows dropped unless asked for.
    def report_rows(accounts, own, include_zero: false)
      totals = rollup(accounts, own)
      tree(accounts).filter_map do |row|
        total = totals[row[:account].id]
        next if total.zero? && !include_zero

        { id: row[:account].id, name: row[:account].name, depth: row[:depth], amount: money(total) }
      end
    end
  end
end
