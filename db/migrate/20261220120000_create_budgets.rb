class CreateBudgets < ActiveRecord::Migration[8.0]
  def change
    create_table :budgets do |t|
      t.references :workspace, null: false, foreign_key: true
      t.integer :year, null: false
      t.timestamps
    end
    add_index :budgets, [ :workspace_id, :year ], unique: true

    create_table :budget_lines do |t|
      t.references :budget, null: false, foreign_key: { on_delete: :cascade }
      t.references :account, null: false, foreign_key: { on_delete: :restrict }
      t.integer :month, null: false
      t.decimal :amount, precision: 19, scale: 4, null: false
      t.timestamps
    end
    add_index :budget_lines, [ :budget_id, :account_id, :month ], unique: true
    add_check_constraint :budget_lines, "month BETWEEN 1 AND 12", name: "budget_lines_month_valid"
    add_check_constraint :budget_lines, "amount >= 0", name: "budget_lines_amount_non_negative"
  end
end
