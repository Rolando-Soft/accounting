require "test_helper"

class JournalTemplateTest < ActiveSupport::TestCase
  setup do
    @cash = accounts(:one)
    @payable = accounts(:two)
  end

  def build_template(attrs = {}, lines: nil)
    JournalTemplate.new({ name: "Rent" }.merge(attrs)).tap do |template|
      (lines || [
        { account: @cash, entry_type: "credit", amount: 1000 },
        { account: @payable, entry_type: "debit", amount: 1000 }
      ]).each { |line| template.lines.build(line) }
    end
  end

  test "valid with two balanced lines" do
    assert build_template.valid?
  end

  test "requires a name unique within the workspace" do
    build_template.save!
    assert_not build_template.valid?
  end

  test "requires at least two lines" do
    template = build_template(lines: [ { account: @cash, entry_type: "debit", amount: 5 } ])
    assert_not template.valid?
    assert_includes template.errors.full_messages, "Template must have at least two lines"
  end

  test "amounts are optional" do
    template = build_template(lines: [
      { account: @cash, entry_type: "credit" },
      { account: @payable, entry_type: "debit" }
    ])
    assert template.valid?
  end

  test "fully specified lines must balance" do
    template = build_template(lines: [
      { account: @cash, entry_type: "credit", amount: 900 },
      { account: @payable, entry_type: "debit", amount: 1000 }
    ])
    assert_not template.valid?
  end

  test "line amount strips comma separators" do
    line = JournalTemplateLine.new(amount: "1,500.00")
    assert_equal 1500, line.amount
  end

  test "rejects an account from another workspace" do
    other = Account.unscoped.create!(name: "Other", account_type: :asset, cash_flow_category: :cash, workspace: workspaces(:two))
    template = build_template(lines: [
      { account: other, entry_type: "credit" },
      { account: @payable, entry_type: "debit" }
    ])
    assert_not template.valid?
  end

  test "is scoped to the current workspace" do
    build_template.save!
    Current.workspace = workspaces(:three)
    assert_empty JournalTemplate.all
  end

  test "from_transaction copies payee, description and entries" do
    transaction = JournalTransaction.create!(date: Date.current, payee: "Landlord", description: "Rent", entries_attributes: [
      { account: @cash, amount: 1000, entry_type: "credit" },
      { account: @payable, amount: 1000, entry_type: "debit" }
    ])
    template = JournalTemplate.from_transaction(transaction)
    assert_equal "Landlord", template.payee
    assert_equal 2, template.lines.size
    assert_equal [ 1000, 1000 ], template.lines.map(&:amount)
  end

  test "an account used by a template cannot be deleted" do
    build_template.save!
    assert_not @cash.destroy
  end
end
