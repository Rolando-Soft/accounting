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
