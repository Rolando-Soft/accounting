module ClaudeTools
  class AccountLedger < Base
    tool_name "account_ledger"
    description "The transactions posted to one account (a parent account includes its children), oldest first, " \
                "with the opening balance before the range and a running balance. Use list_accounts for ids."
    input_schema(
      properties: {
        account_id: { type: "integer" },
        from: { type: "string", description: "YYYY-MM-DD, inclusive. Defaults to 90 days ago." },
        to: { type: "string", description: "YYYY-MM-DD, inclusive. Defaults to today." },
        limit: { type: "integer", description: "Max rows (default 100, max 500). The newest rows are kept if truncated." }
      },
      required: [ "account_id" ]
    )

    def self.run(args)
      account = Account.find_by(id: args[:account_id]) or raise ToolError, "No account with id #{args[:account_id]} in this workspace"
      to = date_arg(args[:to], default: Date.current, name: "to")
      from = date_arg(args[:from], default: to - 90.days, name: "from")
      raise ToolError, "from must not be after to" if from > to

      limit = int_arg(args[:limit], default: 100, max: 500)
      ids = Ledger.descendant_ids(account)
      scope = Account.where(id: ids)
      opening = Ledger.balances(scope, upto: from - 1.day).values.sum(0.to_d)

      entries = Entry.where(account_id: ids).joins(:journal_transaction)
        .where(journal_transactions: { date: from..to })
        .includes(:account, :project, journal_transaction: { entries: :account })
        .order("journal_transactions.date", "journal_transactions.id", "entries.id").to_a
      running = opening
      rows = entries.map do |entry|
        running += entry.signed_amount
        transaction = entry.journal_transaction
        others = transaction.entries.reject { |other| ids.include?(other.account_id) }.map { |other| other.account.name }.uniq
        {
          date: transaction.date.iso8601, transaction_id: transaction.id, payee: transaction.payee,
          description: entry.description.presence || transaction.description,
          other_account: others.size > 1 ? "Split - Multiple Accounts" : others.first,
          side: entry.entry_type, amount: money(entry.amount), project: entry.project&.name,
          reconciliation: entry.reconciliation_status, balance: money(running)
        }.compact
      end
      truncated = rows.size > limit
      {
        account: { id: account.id, name: account.name, type: account.account_type },
        from: from.iso8601, to: to.iso8601, opening_balance: money(opening), closing_balance: money(running),
        entry_count: rows.size, truncated: truncated, entries: rows.last(limit)
      }
    end
  end
end
