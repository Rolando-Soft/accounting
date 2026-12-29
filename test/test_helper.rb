ENV["RAILS_ENV"] ||= "test"
require_relative "../config/environment"
require "rails/test_help"
require_relative "support/xlsx_reader"

module ActiveSupport
  class TestCase
    # Run tests in parallel with specified workers
    parallelize(workers: :number_of_processors)

    # Setup all fixtures in test/fixtures/*.yml for all tests in alphabetical order.
    fixtures :all

    # Model tests create records directly (no request/controller involved),
    # so they need an explicit Current.workspace; request/controller tests
    # overwrite this via ApplicationController's own before_action anyway.
    setup { Current.workspace = workspaces(:one) }
    teardown { Current.reset }

    # Add more helper methods to be used by all tests here...

    # Wipes every record in the app, in FK-safe order. Used by tests that
    # simulate "no User exists yet" (e.g. the one-time setup flow) — plain
    # User.delete_all isn't enough once Workspace (and everything under it)
    # has a required, FK-enforced belongs_to :user.
    def delete_all_records!
      BudgetLine.delete_all
      Budget.unscoped.delete_all
      JournalTemplateLine.delete_all
      JournalTemplate.unscoped.delete_all
      Entry.delete_all
      JournalTransaction.unscoped.delete_all
      Account.unscoped.delete_all
      Project.unscoped.delete_all
      Session.delete_all
      ApiToken.delete_all
      Workspace.delete_all
      User.delete_all
    end
  end
end

module SignInHelper
  # For ActionDispatch::IntegrationTest — posts straight to the sessions
  # controller rather than driving a browser. All fixture users share the
  # "password" password set in test/fixtures/users.yml.
  def sign_in_as(user, password: "password")
    post session_url, params: { email_address: user.email_address, password: password }
  end
end

ActionDispatch::IntegrationTest.include SignInHelper
