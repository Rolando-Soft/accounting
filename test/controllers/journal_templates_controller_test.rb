require "test_helper"

class JournalTemplatesControllerTest < ActionDispatch::IntegrationTest
  setup do
    sign_in_as users(:one)
    Current.workspace = users(:one).workspaces.order(:id).first
    @cash = Account.create!(name: "Cash", account_type: :asset, cash_flow_category: :cash)
    @payable = Account.create!(name: "Rent Expense", account_type: :expense, cash_flow_category: :operating)
    @template = JournalTemplate.create!(name: "Rent", payee: "Landlord", lines_attributes: [
      { account_id: @cash.id, entry_type: "credit", amount: "1,000.00" },
      { account_id: @payable.id, entry_type: "debit" }
    ])
  end

  test "index lists templates" do
    get journal_templates_url
    assert_response :success
    assert_select "td", text: "Rent"
  end

  test "create saves a template with lines" do
    assert_difference({ "JournalTemplate.count" => 1, "JournalTemplateLine.count" => 2 }) do
      post journal_templates_url, params: { journal_template: { name: "Payroll", lines_attributes: {
        "0" => { account_id: @cash.id, entry_type: "credit", amount: "" },
        "1" => { account_id: @payable.id, entry_type: "debit", amount: "" },
        "2" => { account_id: "", entry_type: "debit", amount: "" }
      } } }
    end
    assert_redirected_to journal_templates_url
  end

  test "create rerenders with errors when invalid" do
    post journal_templates_url, params: { journal_template: { name: "" } }
    assert_response :unprocessable_entity
  end

  test "new from a transaction prefills lines" do
    transaction = JournalTransaction.create!(date: Date.current, entries_attributes: [
      { account: @cash, amount: 50, entry_type: "credit" },
      { account: @payable, amount: 50, entry_type: "debit" }
    ])
    get new_journal_template_url(from_transaction_id: transaction.id)
    assert_response :success
    assert_select "input[name$='[amount]'][value='50.00']", count: 2
  end

  test "destroy removes the template" do
    assert_difference "JournalTemplate.count", -1 do
      delete journal_template_url(@template)
    end
  end

  test "another workspace's template is not reachable" do
    foreign = Account.unscoped.create!(name: "Theirs A", account_type: :asset, cash_flow_category: :cash, workspace: workspaces(:two))
    foreign_b = Account.unscoped.create!(name: "Theirs B", account_type: :expense, cash_flow_category: :operating, workspace: workspaces(:two))
    template = JournalTemplate.unscoped.new(name: "Theirs", workspace: workspaces(:two))
    template.lines.build(account: foreign, entry_type: "debit")
    template.lines.build(account: foreign_b, entry_type: "credit")
    template.save!

    get edit_journal_template_url(template)
    assert_response :not_found
  end

  test "new journal transaction prefills from a template" do
    get new_journal_transaction_url(template_id: @template.id)
    assert_response :success
    assert_select "input[name='journal_transaction[payee]'][value='Landlord']"
    assert_select "input[name$='[credit_amount]'][value='1,000.00']"
  end

  test "new journal transaction ignores an unknown template id" do
    get new_journal_transaction_url(template_id: 0)
    assert_response :success
  end
end
