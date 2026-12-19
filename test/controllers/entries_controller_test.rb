require "test_helper"

class EntriesControllerTest < ActionDispatch::IntegrationTest
  setup do
    sign_in_as users(:one)
    # ApplicationController falls back to the lowest-id workspace when the
    # session has none selected yet, so the account/transaction used here
    # must live in that same workspace or the register's default_scope
    # hides them (find_by(id: ...) silently returns nil).
    Current.workspace = Workspace.order(:id).first
    @account = Account.create!(name: "Checking", account_type: :asset, cash_flow_category: :cash)
    @transaction = JournalTransaction.new(date: Date.current, description: "Opening balance")
    @transaction.save!(validate: false)
    @entry = @transaction.entries.create!(account: @account, entry_type: :debit, amount: 100, reconciliation_status: :cleared)
  end

  test "index filters the register by the search term" do
    unrelated = JournalTransaction.new(date: Date.current, payee: "Costco")
    unrelated.entries.build(account: @account, entry_type: :debit, amount: 50)
    unrelated.entries.build(account: @account, entry_type: :credit, amount: 50)
    unrelated.save!

    get entries_url, params: { account_id: @account.id, q: "opening" }

    assert_match "Opening balance", response.body
    assert_no_match "Costco", response.body
  end

  test "index matches the search term against the transaction's other entry" do
    expense_account = Account.create!(name: "Dining Out", account_type: :expense, cash_flow_category: :operating)
    jt = JournalTransaction.new(date: Date.current)
    jt.entries.build(account: @account, entry_type: :credit, amount: 42.17)
    jt.entries.build(account: expense_account, entry_type: :debit, amount: 42.17, description: "Team lunch")
    jt.save!

    get entries_url, params: { account_id: @account.id, q: "team lunch" }

    assert_match "42.17", response.body
  end

  test "index excludes inactive accounts from the account switcher" do
    inactive = Account.create!(name: "Old Savings", account_type: :asset, cash_flow_category: :cash, active: false)

    get entries_url, params: { account_id: @account.id }

    assert_select "select#account_id option[value='#{inactive.id}']", count: 0
  end

  test "index still offers the currently selected account even if it's inactive" do
    @account.update!(active: false)

    get entries_url, params: { account_id: @account.id }

    assert_select "select#account_id option[value='#{@account.id}']", count: 1
  end

  test "reconcile clears the statement balance from the redirect so the button doesn't stay enabled" do
    return_to = "/entries?account_id=#{@account.id}&statement_balance=100.00"

    post reconcile_entries_url, params: {
      account_id: @account.id,
      view_filter: "all_dates",
      statement_balance: "100.00",
      return_to: return_to
    }

    assert_redirected_to "/entries?account_id=#{@account.id}"
    assert @entry.reload.reconciled?
  end
end
