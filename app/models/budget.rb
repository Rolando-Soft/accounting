# One budget per workspace per calendar year. Its lines are planned monthly
# amounts per leaf account, for the account types a budget can track:
# income and expense (the amount is the account's normal-direction total,
# same as the Income Statement) and liability (the amount is planned
# *payments* — debits that pay the balance down, e.g. a credit card or loan
# payment — not new charges/borrowing). Not Entries: nothing outside the
# budget screens and budget reports reads these.
#
# Asset accounts can be budgeted too (savings and similar), but only the ones
# opted in via Account#budgeted. They're treated exactly like liability
# payments: the amount is planned *deposits* (debits), and withdrawals never
# reduce the actual.
class Budget < ApplicationRecord
  include WorkspaceScoped

  BUDGETABLE_TYPES = %w[income expense liability asset].freeze

  # Headings above each type's block in the budget grid.
  GRID_HEADINGS = {
    "income" => "Income",
    "expense" => "Expense",
    "liability" => "Liabilities — planned payments",
    "asset" => "Savings & transfers — planned deposits"
  }.freeze

  has_many :lines, class_name: "BudgetLine", dependent: :delete_all

  validates :year, numericality: { only_integer: true, in: 2000..2100 }
  validates :year, uniqueness: { scope: :workspace_id }

  # The amount an entry counts as "actual" against a budget line: the
  # account's signed movement for income/expense, but only the debit side
  # for a liability (a payment) or an asset (a deposit), so new charges on
  # a credit card or withdrawals from savings never offset the amounts
  # being budgeted.
  def self.actual_amount(entry)
    if entry.account.liability? || entry.account.asset?
      entry.debit? ? entry.amount : 0
    else
      entry.signed_amount
    end
  end

  # Leaf accounts to show in the grid: budgetable accounts that are
  # active, plus any account that already has a line (an inactive one, or
  # an asset/liability since un-ticked on the Budget accounts screen) so
  # its plan stays editable.
  def accounts_for_grid
    with_lines = lines.select(:account_id)
    Account.postable.where(account_type: BUDGETABLE_TYPES)
      .where("accounts.id IN (:lines) OR (accounts.active = :active AND accounts.id IN (:budgetable))",
             lines: with_lines, active: true, budgetable: Account.budgetable.select(:id))
      .ordered_by_type
  end

  # The grid's rows for one type, in parent/child order: [{ account:, depth:,
  # leaf: }]. Parents (non-editable headings) appear only when they have a
  # budgetable descendant in the grid, so the tree reads like the chart of
  # accounts. Same alphabetical-per-level ordering as the reports' trees.
  def grid_rows(type, leaves)
    self.class.tree_rows(type, leaves)
  end

  def self.tree_rows(type, leaves)
    leaf_ids = leaves.select { |account| account.account_type == type }.map(&:id).to_set
    all = Account.where(account_type: type).to_a
    by_id = all.index_by(&:id)
    shown = leaf_ids.dup
    leaf_ids.each do |id|
      parent_id = by_id[id]&.parent_id
      while parent_id && shown.add?(parent_id)
        parent_id = by_id[parent_id]&.parent_id
      end
    end
    walk = lambda do |parent_id, depth|
      all.select { |a| a.parent_id == parent_id && shown.include?(a.id) }.sort_by(&:name).flat_map do |account|
        [ { account: account, depth: depth, leaf: leaf_ids.include?(account.id) } ] + walk.call(account.id, depth + 1)
      end
    end
    walk.call(nil, 0)
  end

  # { account_id => { month => amount } } for the grid's inputs.
  def amounts_by_account
    lines.each_with_object(Hash.new { |h, k| h[k] = {} }) { |line, h| h[line.account_id][line.month] = line.amount }
  end

  # Replaces the plan from the grid's { account_id => { month => "1,200.00" } }
  # params. Blank or zero removes the line, so unbudgeted stays unbudgeted.
  def save_amounts(raw)
    allowed = accounts_for_grid.pluck(:id).to_set
    existing = lines.index_by { |line| [ line.account_id, line.month ] }
    transaction do
      raw.to_h.each do |account_id, months|
        next unless allowed.include?(account_id.to_i)

        months.each do |month, value|
          key = [ account_id.to_i, month.to_i ]
          amount = value.to_s.delete(",").strip.to_d
          line = existing[key]
          if amount.zero?
            line&.destroy!
          elsif line
            line.update!(amount: amount)
          else
            lines.create!(account_id: key[0], month: key[1], amount: amount)
          end
        end
      end
    end
    true
  rescue ActiveRecord::RecordInvalid => e
    errors.add(:base, e.message)
    false
  end

  # Copies another budget's lines into this (saved) one — the "carry over,
  # then edit" starting point for a new year. Skips accounts that are no
  # longer budgetable (e.g. since turned into a parent).
  def copy_lines_from(source)
    allowed = Account.budgetable.pluck(:id).to_set
    source.lines.each do |line|
      lines.create!(account_id: line.account_id, month: line.month, amount: line.amount) if allowed.include?(line.account_id)
    end
  end
end
