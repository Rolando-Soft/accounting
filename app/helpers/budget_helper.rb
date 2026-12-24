module BudgetHelper
  # Only income is better when the actual runs above plan. Expenses and
  # liability payments are both money going out (the same outflows the
  # budget grid's "Available to allocate" subtracts), so for them paying
  # or spending more than planned is the unfavorable direction.
  HIGHER_IS_BETTER = %w[income].freeze

  def budget_variance_class(type, variance)
    return "text-gray-500" if variance.zero?

    favorable = HIGHER_IS_BETTER.include?(type) ? variance.positive? : variance.negative?
    favorable ? "text-green-600" : "text-red-600"
  end

  # "+$50.00" / "-$50.00" — the sign carries the meaning alongside the color.
  def signed_currency(amount)
    return number_to_currency(0) if amount.zero?

    "#{amount.positive? ? "+" : "-"}#{number_to_currency(amount.abs)}"
  end

  def budget_outflow?(type)
    !HIGHER_IS_BETTER.include?(type)
  end

  def budget_percent(actual, budget)
    budget.zero? ? "—" : number_to_percentage(actual * 100.0 / budget, precision: 0)
  end

  # A row is hidden when every number is zero (when hiding zeros) or when
  # it's a child row and children are collapsed.
  def budget_row_visible?(row, hide_zero:, show_children:)
    return false if row[:depth].positive? && !show_children

    !(hide_zero && row[:values].values.all?(&:zero?))
  end
end
