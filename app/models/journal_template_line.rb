class JournalTemplateLine < ApplicationRecord
  belongs_to :journal_template, inverse_of: :lines
  belongs_to :account
  belongs_to :project, optional: true

  enum :entry_type, { debit: 0, credit: 1 }

  validates :entry_type, presence: true
  validates :amount, numericality: { greater_than: 0 }, allow_nil: true
  validate :account_must_be_postable
  validate :references_must_share_workspace

  # The form shows amounts with comma thousands separators ("1,500.00");
  # strip them before casting, since BigDecimal silently truncates at the
  # first comma. A blank amount is fine — it's optional on a template line.
  def amount=(value)
    super(value.is_a?(String) ? value.delete(",").presence : value)
  end

  private

  def account_must_be_postable
    return unless account

    errors.add(:account, "is a parent account; use one of its child accounts instead") if account.children.exists? || account.is_parent?
  end

  def references_must_share_workspace
    workspace_id = journal_template&.workspace_id
    return unless workspace_id

    errors.add(:account, "does not belong to this workspace") if account && account.workspace_id != workspace_id
    errors.add(:project, "does not belong to this workspace") if project && project.workspace_id != workspace_id
  end
end
