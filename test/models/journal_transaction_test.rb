require "test_helper"

class JournalTransactionTest < ActiveSupport::TestCase
  def setup
    @account = Account.create!(name: "Savings", account_type: :asset, cash_flow_category: :operating)
  end

  test "is valid with balanced entries" do
    jt = JournalTransaction.new(date: Date.today)
    jt.entries.build(account: @account, entry_type: :debit, amount: 100)
    jt.entries.build(account: @account, entry_type: :credit, amount: 100)
    assert jt.valid?
  end

  test "is invalid with unbalanced entries" do
    jt = JournalTransaction.new(date: Date.today)
    jt.entries.build(account: @account, entry_type: :debit, amount: 100)
    jt.entries.build(account: @account, entry_type: :credit, amount: 50)
    assert_not jt.valid?
    assert_match /Transaction is not balanced/, jt.errors[:base].first
  end

  test "is invalid with no entries" do
    jt = JournalTransaction.new(date: Date.today)
    assert_not jt.valid?
    assert_includes jt.errors[:base], "Transaction must have at least two entries"
  end

  test "is invalid with only one entry" do
    jt = JournalTransaction.new(date: Date.today)
    jt.entries.build(account: @account, entry_type: :debit, amount: 100)
    assert_not jt.valid?
    assert_includes jt.errors[:base], "Transaction must have at least two entries"
  end

  test "is invalid without a date" do
    jt = JournalTransaction.new
    assert_not jt.valid?
    assert_includes jt.errors[:date], "can't be blank"
  end

  test "search matches by payee, typo-tolerant" do
    match = JournalTransaction.new(date: Date.today, payee: "Amazon")
    match.entries.build(account: @account, entry_type: :debit, amount: 10)
    match.entries.build(account: @account, entry_type: :credit, amount: 10)
    match.save!

    other = JournalTransaction.new(date: Date.today, payee: "Costco")
    other.entries.build(account: @account, entry_type: :debit, amount: 10)
    other.entries.build(account: @account, entry_type: :credit, amount: 10)
    other.save!

    assert_includes JournalTransaction.search("amazn"), match
    assert_not_includes JournalTransaction.search("amazn"), other
  end

  test "search matches by transaction description" do
    match = JournalTransaction.new(date: Date.today, description: "Annual software renewal")
    match.entries.build(account: @account, entry_type: :debit, amount: 10)
    match.entries.build(account: @account, entry_type: :credit, amount: 10)
    match.save!

    other = JournalTransaction.new(date: Date.today, description: "Office supplies")
    other.entries.build(account: @account, entry_type: :debit, amount: 10)
    other.entries.build(account: @account, entry_type: :credit, amount: 10)
    other.save!

    assert_includes JournalTransaction.search("renewal"), match
    assert_not_includes JournalTransaction.search("renewal"), other
  end

  test "search matches by an entry's own description" do
    match = JournalTransaction.new(date: Date.today)
    match.entries.build(account: @account, entry_type: :debit, amount: 50, description: "Conference travel")
    match.entries.build(account: @account, entry_type: :credit, amount: 50)
    match.save!

    other = JournalTransaction.new(date: Date.today)
    other.entries.build(account: @account, entry_type: :debit, amount: 50, description: "Client lunch")
    other.entries.build(account: @account, entry_type: :credit, amount: 50)
    other.save!

    assert_includes JournalTransaction.search("travel"), match
    assert_not_includes JournalTransaction.search("travel"), other
  end

  test "search matches by an entry's amount" do
    match = JournalTransaction.new(date: Date.today)
    match.entries.build(account: @account, entry_type: :debit, amount: 54.32)
    match.entries.build(account: @account, entry_type: :credit, amount: 54.32)
    match.save!

    other = JournalTransaction.new(date: Date.today)
    other.entries.build(account: @account, entry_type: :debit, amount: 10)
    other.entries.build(account: @account, entry_type: :credit, amount: 10)
    other.save!

    assert_includes JournalTransaction.search("54.32"), match
    assert_not_includes JournalTransaction.search("54.32"), other
  end

  test "search returns everything when the term is blank" do
    jt = JournalTransaction.new(date: Date.today)
    jt.entries.build(account: @account, entry_type: :debit, amount: 10)
    jt.entries.build(account: @account, entry_type: :credit, amount: 10)
    jt.save!

    assert_includes JournalTransaction.search(""), jt
  end
end
