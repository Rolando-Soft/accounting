require "test_helper"

class JournalTransactionsControllerTest < ActionDispatch::IntegrationTest
  setup do
    sign_in_as users(:one)
    Current.workspace = Workspace.order(:id).first
  end

  test "new excludes inactive accounts from the entry account picker" do
    inactive = Account.create!(name: "Old Savings", account_type: :asset, cash_flow_category: :cash, active: false)

    get new_journal_transaction_url

    assert_select "select[data-account-combobox-target='select'] option[value='#{inactive.id}']", count: 0
  end

  test "edit still offers an entry's already-selected account even if it's inactive" do
    account = Account.create!(name: "Checking", account_type: :asset, cash_flow_category: :cash)
    expense_account = Account.create!(name: "Expense", account_type: :expense, cash_flow_category: :operating)
    transaction = JournalTransaction.create!(date: Date.current, description: "test", entries_attributes: [
      { account: account, amount: 100.00, entry_type: "debit" },
      { account: expense_account, amount: 100.00, entry_type: "credit" }
    ])
    account.update!(active: false)

    get edit_journal_transaction_url(transaction)

    assert_select "select[data-account-combobox-target='select'] option[value='#{account.id}']", count: 1
  end
end
