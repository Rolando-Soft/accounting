require "mcp"

# Shared plumbing for the read-only MCP tools: runs each tool inside the
# token's workspace, parses dates, and wraps results/errors as MCP responses.
# A subclass sets its name/description/schema and implements `run(args)`,
# returning a Hash.
module ClaudeTools
  class ToolError < StandardError; end

  class Base < MCP::Tool
    class << self
      # MCP::Tool keeps annotations per class, so every tool gets the same
      # read-only marking here rather than relying on inheritance.
      def inherited(subclass)
        super
        subclass.annotations(read_only_hint: true, destructive_hint: false, idempotent_hint: true, open_world_hint: false)
      end

      def call(server_context:, **args)
        workspace = server_context.fetch(:workspace)
        result = Current.set(workspace: workspace) { run(args) }
        MCP::Tool::Response.new([ { type: "text", text: JSON.generate(result) } ])
      rescue ToolError, ArgumentError => e
        MCP::Tool::Response.new([ { type: "text", text: e.message } ], error: true)
      end

      def date_arg(value, default: nil, name: "date")
        return default if value.blank?

        Date.iso8601(value.to_s)
      rescue Date::Error
        raise ToolError, "#{name} must be a date like 2026-03-31"
      end

      def int_arg(value, default:, max:)
        value.nil? ? default : [ [ value.to_i, 1 ].max, max ].min
      end

      def money(value)
        Ledger.money(value)
      end
    end
  end
end
