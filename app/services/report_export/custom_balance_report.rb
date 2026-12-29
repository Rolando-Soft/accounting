module ReportExport
  module CustomBalanceReport
    module_function

    # columns: @columns from ReportsController#custom_balance_report (:as_of,
    # :rollups, :totals); root_ids: the selected top-level accounts a
    # section's total adds up.
    def sheet(columns:, trees:, root_ids:, hide_zero:, workspace:)
      sheet = Sheet.new(
        name: "Custom Balance Report",
        title_lines: ReportExport.title_lines("Custom Balance Report", workspace, "As of #{columns.map { |c| c[:as_of].strftime('%b %-d, %Y') }.join(' · ')}"),
        headers: [ "Account", *columns.map { |c| c[:as_of].strftime("%b %-d, %Y") } ],
        filename: ReportExport.filename("custom-balance-report", columns.first[:as_of].iso8601, workspace.name)
      )
      cols = (1..columns.size).to_a

      ReportsController::CUSTOM_BALANCE_REPORT_TYPE_LABELS.each do |type, label|
        next if trees[type].empty?

        sheet.section(label)
        roots = Tree.emit(sheet, type, rows: trees[type], hide_zero: hide_zero, roots: ->(row) { root_ids.include?(row[:account].id) },
                          values_for: ->(account) { columns.map { |c| c[:rollups][type][account.id] } })
        totals = columns.map { |c| c[:totals][type] }
        sheet.add("total_#{type}", "Total #{label}",
                  cols.zip(totals).to_h { |col, v| [ col, roots.any? ? Sheet.sum_of(roots, col, v) : Sheet.num(v) ] }, kind: :total)
      end
      sheet.note("No accounts selected.") if sheet.rows.empty?
      sheet
    end
  end
end
