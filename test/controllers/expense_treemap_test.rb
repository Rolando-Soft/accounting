require "test_helper"

class ExpenseTreemapTest < ActionDispatch::IntegrationTest
  setup do
    sign_in_as users(:one)
    Current.workspace = users(:one).workspaces.order(:id).first
    @checking = Account.create!(name: "Test Checking", account_type: :asset, cash_flow_category: :cash)
    @rent = Account.create!(name: "Test Rent", account_type: :expense, cash_flow_category: :operating)
    @food = Account.create!(name: "Test Food", account_type: :expense, cash_flow_category: :operating)
    @gym = Account.create!(name: "Test Gym", account_type: :expense, cash_flow_category: :operating)
    [ [ @rent, 1000 ], [ @food, 300 ], [ @gym, 50 ] ].each do |account, amount|
      JournalTransaction.create!(date: Date.current, entries_attributes: [
        { account: account, entry_type: "debit", amount: amount }, { account: @checking, entry_type: "credit", amount: amount }
      ])
    end
  end

  def chart_names
    json = css_select("[data-controller='treemap-chart']").first&.[]("data-treemap-chart-tiles-value")
    json ? JSON.parse(json).map { |tile| tile["name"] } : []
  end

  test "every expense is shown and ticked by default" do
    get expense_treemap_url
    assert_response :success
    assert_equal [ "Test Rent", "Test Food", "Test Gym" ], chart_names
    assert_select "input[type=checkbox][checked]", count: 3
    assert_select "td", text: "$1,350.00"
  end

  test "excluded expenses leave the chart but stay listed, unticked, so they can be brought back" do
    get expense_treemap_url, params: { exclude_ids: [ @rent.id ] }
    assert_equal [ "Test Food", "Test Gym" ], chart_names
    assert_select "td", text: "Test Rent"
    assert_select "input#show_#{@rent.id}[checked]", count: 0
    assert_select "input#show_#{@food.id}[checked]", count: 1
    assert_select "input[name='exclude_ids[]'][value='#{@rent.id}']:not([disabled])", count: 1
    assert_select "input[name='exclude_ids[]'][value='#{@food.id}'][disabled]", count: 1
    assert_select "td", text: "$350.00" # total shown
    assert_select "a", text: "Show all"
  end

  test "excluding everything says so instead of drawing an empty chart" do
    get expense_treemap_url, params: { exclude_ids: [ @rent.id, @food.id, @gym.id ] }
    assert_response :success
    assert_empty chart_names
    assert_select "p", text: /Every expense is hidden/
    assert_select "td", text: "Test Rent"
  end

  test "an exclusion for an account with no activity in the range is kept" do
    other = Account.create!(name: "Test Idle", account_type: :expense, cash_flow_category: :operating)
    get expense_treemap_url, params: { exclude_ids: [ other.id ] }
    assert_select "input[name='exclude_ids[]'][value='#{other.id}']:not([disabled])", count: 1
    assert_equal [ "Test Rent", "Test Food", "Test Gym" ], chart_names
  end

  test "show all drops the exclusions but keeps the other filters" do
    get expense_treemap_url, params: { exclude_ids: [ @rent.id ], view_filter: "this_year" }
    assert_select "a[href='#{expense_treemap_path(view_filter: 'this_year')}']", text: "Show all"
  end
end
