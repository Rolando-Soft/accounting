class BudgetLine < ApplicationRecord
  belongs_to :budget
  belongs_to :account

  validates :month, numericality: { only_integer: true, in: 1..12 }
  validates :amount, numericality: { greater_than_or_equal_to: 0 }
  validates :account_id, uniqueness: { scope: [ :budget_id, :month ] }
  validate :account_must_be_budgetable

  private
  def account_must_be_budgetable
    return unless account

    unless Budget::BUDGETABLE_TYPES.include?(account.account_type)
      errors.add(:account, "must be an income, expense, asset, or liability account")
    end
    if account.children.exists? || account.is_parent?
      errors.add(:account, "has sub-accounts; budget one of its child accounts instead")
    end
  end
end
