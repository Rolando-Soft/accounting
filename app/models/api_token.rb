# A bearer token that lets an MCP client (Claude Desktop, claude.ai, Claude
# Code) read one workspace's data, read-only. Tied to one user and one
# workspace; only a SHA-256 digest is stored, so the plain token is shown
# exactly once, when it's created.
class ApiToken < ApplicationRecord
  PREFIX = "acct_".freeze

  belongs_to :user
  belongs_to :workspace

  validates :name, presence: true
  validate :workspace_belongs_to_user

  # Set only on the instance that just generated it, for one-time display.
  attr_reader :plain_token

  before_validation :generate_token, on: :create

  def self.digest(plain)
    Digest::SHA256.hexdigest(plain.to_s)
  end

  # The token's record for a presented bearer value, or nil. The workspace
  # is re-checked against the user's own workspaces on every lookup, so a
  # token can never reach a workspace its user no longer owns.
  def self.authenticate(plain)
    return nil if plain.blank?

    token = find_by(token_digest: digest(plain))
    token if token && token.user.workspaces.exists?(id: token.workspace_id)
  end

  def touch_last_used!
    update_column(:last_used_at, Time.current) if last_used_at.nil? || last_used_at < 1.minute.ago
  end

  private

  def generate_token
    @plain_token = PREFIX + SecureRandom.base58(40)
    self.token_digest = self.class.digest(@plain_token)
    self.last_four = @plain_token.last(4)
  end

  def workspace_belongs_to_user
    return unless user && workspace

    errors.add(:workspace, "must be one of your own workspaces") unless user.workspaces.exists?(id: workspace_id)
  end
end
