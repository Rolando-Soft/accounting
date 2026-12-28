module ClaudeTools
  class SearchTransactions < Base
    tool_name "search_transactions"
    description "Find journal transactions by text (payee, description, entry description), account, project, " \
                "date range or an amount range on any of their entries. Newest first, each with all its entries."
    input_schema(properties: {
      text: { type: "string", description: "Case-insensitive substring of payee or description." },
      account_id: { type: "integer", description: "Only transactions touching this account (or its children)." },
      project_id: { type: "integer" },
      from: { type: "string", description: "YYYY-MM-DD, inclusive." },
      to: { type: "string", description: "YYYY-MM-DD, inclusive." },
      min_amount: { type: "number", description: "An entry of at least this amount." },
      max_amount: { type: "number", description: "An entry of at most this amount." },
      limit: { type: "integer", description: "Max transactions (default 25, max 100)." }
    })

    def self.run(args)
      limit = int_arg(args[:limit], default: 25, max: 100)
      from = date_arg(args[:from], name: "from")
      to = date_arg(args[:to], name: "to")
      scope = JournalTransaction.all
      scope = scope.where(date: from..) if from
      scope = scope.where(date: ..to) if to
      if args[:text].present?
        like = "%#{ActiveRecord::Base.sanitize_sql_like(args[:text].strip.downcase)}%"
        scope = scope.where(
          "LOWER(journal_transactions.payee) LIKE :q OR LOWER(journal_transactions.description) LIKE :q OR " \
          "EXISTS (SELECT 1 FROM entries e WHERE e.journal_transaction_id = journal_transactions.id AND LOWER(e.description) LIKE :q)", q: like
        )
      end
      entry_filter = Entry.all
      if args[:account_id].present?
        account = Account.find_by(id: args[:account_id]) or raise ToolError, "No account with id #{args[:account_id]} in this workspace"
        entry_filter = entry_filter.where(account_id: Ledger.descendant_ids(account))
      end
      entry_filter = entry_filter.where(project_id: args[:project_id]) if args[:project_id].present?
      entry_filter = entry_filter.where(amount: args[:min_amount]..) if args[:min_amount]
      entry_filter = entry_filter.where(amount: ..args[:max_amount]) if args[:max_amount]
      if entry_filter.where_clause.any?
        scope = scope.where(id: entry_filter.select(:journal_transaction_id))
      end
      total = scope.count
      transactions = scope.includes(entries: %i[account project]).order(date: :desc, id: :desc).limit(limit)
      {
        matched: total, returned: [ total, limit ].min,
        transactions: transactions.map do |transaction|
          {
            id: transaction.id, date: transaction.date&.iso8601, payee: transaction.payee, description: transaction.description,
            entries: transaction.entries.sort_by(&:id).map do |entry|
              { account: entry.account.name, account_id: entry.account_id, side: entry.entry_type, amount: money(entry.amount),
                description: entry.description, project: entry.project&.name }.compact
            end
          }.compact
        end
      }
    end
  end
end
