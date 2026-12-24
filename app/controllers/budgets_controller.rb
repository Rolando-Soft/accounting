class BudgetsController < ApplicationController
  before_action :set_budget, only: %i[edit update destroy]

  def index
    @budgets = Budget.order(year: :desc)
    @line_counts = BudgetLine.where(budget_id: @budgets.map(&:id)).group(:budget_id).count
  end

  def new
    year = params[:year].presence&.to_i || Date.current.year
    existing = Budget.find_by(year: year)
    return redirect_to(edit_budget_path(existing)) if existing

    @budget = Budget.new(year: year)
    @previous_budget = Budget.find_by(year: year - 1)
  end

  def create
    @budget = Budget.new(year: params.dig(:budget, :year))
    source = Budget.find_by(year: @budget.year.to_i - 1) if params[:carry_over] == "1"
    if @budget.save
      @budget.copy_lines_from(source) if source
      redirect_to edit_budget_path(@budget), notice: "#{@budget.year} budget created."
    else
      @previous_budget = Budget.find_by(year: @budget.year.to_i - 1)
      render :new, status: :unprocessable_entity
    end
  end

  def edit
    load_grid
  end

  def update
    if @budget.save_amounts(params[:amounts]&.to_unsafe_h || {})
      redirect_to edit_budget_path(@budget), notice: "#{@budget.year} budget saved."
    else
      load_grid
      render :edit, status: :unprocessable_entity
    end
  end

  def destroy
    @budget.destroy
    redirect_to budgets_path, notice: "#{@budget.year} budget deleted.", status: :see_other
  end

  private
  def set_budget
    @budget = Budget.find(params[:id])
  end

  def load_grid
    @accounts = @budget.accounts_for_grid.to_a
    @amounts = @budget.amounts_by_account
  end
end
