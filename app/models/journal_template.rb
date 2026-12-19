class JournalTemplate < ApplicationRecord
  include WorkspaceScoped

  has_many :lines, -> { order(:position, :id) }, class_name: "JournalTemplateLine", dependent: :destroy, inverse_of: :journal_template
  accepts_nested_attributes_for :lines, allow_destroy: true,
    reject_if: ->(attrs) { attrs.values_at("account_id", "amount", "description", "project_id").all?(&:blank?) }

  validates :name, presence: true, uniqueness: { scope: :workspace_id }
  validate :minimum_two_lines
  validate :balanced_when_fully_specified

  before_validation :assign_line_positions

  # Builds an unsaved template pre-filled from an existing transaction's
  # payee/description and entries (amounts included), for "Save as template".
  def self.from_transaction(journal_transaction)
    new(payee: journal_transaction.payee, description: journal_transaction.description).tap do |template|
      journal_transaction.entries.each do |entry|
        template.lines.build(account_id: entry.account_id, project_id: entry.project_id,
          entry_type: entry.entry_type, amount: entry.amount, description: entry.description)
      end
    end
  end

  # Entry attributes for JournalTransactionsController#new to build the
  # form's rows from (the form's DB/CR writers pick the side from whichever
  # is set; a blank amount leaves both empty for the user to fill in).
  def entry_attributes
    lines.map do |line|
      attrs = { account_id: line.account_id, project_id: line.project_id, description: line.description }
      if line.amount.present?
        formatted = ActiveSupport::NumberHelper.number_to_rounded(line.amount, precision: 2, delimiter: ",")
        attrs[line.debit? ? :debit_amount : :credit_amount] = formatted
      end
      attrs
    end
  end

  private

  def live_lines
    lines.reject(&:marked_for_destruction?)
  end

  def minimum_two_lines
    errors.add(:base, "Template must have at least two lines") if live_lines.size < 2
  end

  # Amounts are optional, so balance only means something once every line
  # has one — a partially-filled template is just a prefill.
  def balanced_when_fully_specified
    return if live_lines.size < 2 || live_lines.any? { |l| l.amount.nil? }

    debits = live_lines.select(&:debit?).sum(&:amount)
    credits = live_lines.select(&:credit?).sum(&:amount)
    errors.add(:base, "Template is not balanced: debits (#{debits}) must equal credits (#{credits})") if debits != credits
  end

  def assign_line_positions
    live_lines.each_with_index { |line, index| line.position = index }
  end
end
