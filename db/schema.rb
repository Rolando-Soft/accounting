# This file is auto-generated from the current state of the database. Instead
# of editing this file, please use the migrations feature of Active Record to
# incrementally modify your database, and then regenerate this schema definition.
#
# This file is the source Rails uses to define your schema when running `bin/rails
# db:schema:load`. When creating a new database, `bin/rails db:schema:load` tends to
# be faster and is potentially less error prone than running all of your
# migrations from scratch. Old migrations may fail to apply correctly if those
# migrations use external dependencies or application code.
#
# It's strongly recommended that you check this file into your version control system.

ActiveRecord::Schema[8.0].define(version: 2026_12_28_120000) do
  create_table "accounts", force: :cascade do |t|
    t.string "name"
    t.integer "account_type"
    t.string "description"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "cash_flow_category"
    t.integer "parent_id"
    t.integer "workspace_id", null: false
    t.boolean "is_parent", default: false, null: false
    t.boolean "active", default: true, null: false
    t.boolean "budgeted", default: false, null: false
    t.index ["parent_id"], name: "index_accounts_on_parent_id"
    t.index ["workspace_id"], name: "index_accounts_on_workspace_id"
  end

  create_table "api_tokens", force: :cascade do |t|
    t.integer "user_id", null: false
    t.integer "workspace_id", null: false
    t.string "name", null: false
    t.string "token_digest", null: false
    t.string "last_four", null: false
    t.datetime "last_used_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["token_digest"], name: "index_api_tokens_on_token_digest", unique: true
    t.index ["user_id"], name: "index_api_tokens_on_user_id"
    t.index ["workspace_id"], name: "index_api_tokens_on_workspace_id"
  end

  create_table "budget_lines", force: :cascade do |t|
    t.integer "budget_id", null: false
    t.integer "account_id", null: false
    t.integer "month", null: false
    t.decimal "amount", precision: 19, scale: 4, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id"], name: "index_budget_lines_on_account_id"
    t.index ["budget_id", "account_id", "month"], name: "index_budget_lines_on_budget_id_and_account_id_and_month", unique: true
    t.index ["budget_id"], name: "index_budget_lines_on_budget_id"
    t.check_constraint "amount >= 0", name: "budget_lines_amount_non_negative"
    t.check_constraint "month BETWEEN 1 AND 12", name: "budget_lines_month_valid"
  end

  create_table "budgets", force: :cascade do |t|
    t.integer "workspace_id", null: false
    t.integer "year", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["workspace_id", "year"], name: "index_budgets_on_workspace_id_and_year", unique: true
    t.index ["workspace_id"], name: "index_budgets_on_workspace_id"
  end

  create_table "entries", force: :cascade do |t|
    t.bigint "journal_transaction_id", null: false
    t.bigint "account_id", null: false
    t.decimal "amount", precision: 19, scale: 4, null: false
    t.integer "entry_type", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "reconciliation_status", default: 0, null: false
    t.string "description"
    t.integer "project_id"
    t.index ["account_id", "created_at"], name: "index_entries_on_account_id_and_created_at"
    t.index ["journal_transaction_id"], name: "index_entries_on_journal_transaction_id"
    t.index ["project_id"], name: "index_entries_on_project_id"
    t.index ["reconciliation_status"], name: "index_entries_on_reconciliation_status"
    t.check_constraint "amount > 0", name: "entries_amount_positive"
    t.check_constraint "entry_type IN (0, 1)", name: "entries_entry_type_valid"
  end

  create_table "journal_template_lines", force: :cascade do |t|
    t.integer "journal_template_id", null: false
    t.integer "account_id", null: false
    t.integer "project_id"
    t.integer "entry_type", null: false
    t.decimal "amount", precision: 19, scale: 4
    t.string "description"
    t.integer "position", default: 0, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id"], name: "index_journal_template_lines_on_account_id"
    t.index ["journal_template_id"], name: "index_journal_template_lines_on_journal_template_id"
    t.index ["project_id"], name: "index_journal_template_lines_on_project_id"
    t.check_constraint "amount IS NULL OR amount > 0", name: "journal_template_lines_amount_positive"
    t.check_constraint "entry_type IN (0, 1)", name: "journal_template_lines_entry_type_valid"
  end

  create_table "journal_templates", force: :cascade do |t|
    t.integer "workspace_id", null: false
    t.string "name", null: false
    t.string "payee"
    t.string "description"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["workspace_id", "name"], name: "index_journal_templates_on_workspace_id_and_name", unique: true
    t.index ["workspace_id"], name: "index_journal_templates_on_workspace_id"
  end

  create_table "journal_transactions", force: :cascade do |t|
    t.date "date"
    t.string "description"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "payee"
    t.integer "workspace_id", null: false
    t.index ["payee"], name: "index_journal_transactions_on_payee"
    t.index ["workspace_id"], name: "index_journal_transactions_on_workspace_id"
  end

  create_table "projects", force: :cascade do |t|
    t.integer "workspace_id", null: false
    t.string "name", null: false
    t.string "code"
    t.integer "status", default: 0, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["workspace_id", "code"], name: "index_projects_on_workspace_id_and_code", unique: true
    t.index ["workspace_id", "name"], name: "index_projects_on_workspace_id_and_name", unique: true
    t.index ["workspace_id"], name: "index_projects_on_workspace_id"
  end

  create_table "sessions", force: :cascade do |t|
    t.integer "user_id", null: false
    t.string "ip_address"
    t.string "user_agent"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["user_id"], name: "index_sessions_on_user_id"
  end

  create_table "users", force: :cascade do |t|
    t.string "email_address", null: false
    t.string "password_digest", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.boolean "admin", default: false, null: false
    t.integer "workspace_limit"
    t.index ["email_address"], name: "index_users_on_email_address", unique: true
  end

  create_table "workspaces", force: :cascade do |t|
    t.string "name", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "user_id", null: false
    t.index ["user_id", "name"], name: "index_workspaces_on_user_id_and_name", unique: true
    t.index ["user_id"], name: "index_workspaces_on_user_id"
  end

  add_foreign_key "accounts", "accounts", column: "parent_id"
  add_foreign_key "accounts", "workspaces"
  add_foreign_key "api_tokens", "users"
  add_foreign_key "api_tokens", "workspaces"
  add_foreign_key "budget_lines", "accounts", on_delete: :restrict
  add_foreign_key "budget_lines", "budgets", on_delete: :cascade
  add_foreign_key "budgets", "workspaces"
  add_foreign_key "entries", "accounts", on_delete: :restrict
  add_foreign_key "entries", "journal_transactions", on_delete: :restrict
  add_foreign_key "entries", "projects", on_delete: :restrict
  add_foreign_key "journal_template_lines", "accounts", on_delete: :restrict
  add_foreign_key "journal_template_lines", "journal_templates", on_delete: :cascade
  add_foreign_key "journal_template_lines", "projects", on_delete: :restrict
  add_foreign_key "journal_templates", "workspaces"
  add_foreign_key "journal_transactions", "workspaces"
  add_foreign_key "projects", "workspaces"
  add_foreign_key "sessions", "users"
  add_foreign_key "workspaces", "users"
end
