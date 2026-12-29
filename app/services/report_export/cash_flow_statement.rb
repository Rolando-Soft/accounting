module ReportExport
  module CashFlowStatement
    module_function

    CATEGORIES = [ [ "operating", "Operating Activities" ], [ "investing", "Investing Activities" ],
                   [ "financing", "Financing Activities" ], [ "uncategorized", "Uncategorized" ] ].freeze

    # columns: @columns from ReportsController#cash_flow_statement (:label,
    # :from, :to, :category_rows, :category_totals, :net_change,
    # :beginning_cash, :ending_cash)
    def sheet(columns:, hide_zero:, workspace:)
      n = columns.size
      total_col = n + 1
      all_cols = (1..total_col).to_a
      sheet = Sheet.new(
        name: "Cash Flow Statement",
        title_lines: ReportExport.title_lines("Cash Flow Statement", workspace, "#{columns.first[:from].strftime('%b %-d, %Y')} – #{columns.last[:to].strftime('%b %-d, %Y')}"),
        headers: [ "Account", *columns.map { |c| c[:label] }, "Total" ],
        filename: ReportExport.filename("cash-flow-statement", columns.first[:from].strftime("%Y-%m"), "to", columns.last[:to].strftime("%Y-%m"), workspace.name)
      )

      net_ids = []
      CATEGORIES.each do |category, label|
        next if category == "uncategorized" && columns.none? { |c| c[:category_rows][category].any? }

        sheet.section(label)
        row_ids = []
        columns.first[:category_rows][category].each_index do |index|
          values = columns.map { |c| c[:category_rows][category][index][1] }
          next if hide_zero && values.all?(&:zero?)

          id = "#{category}_#{index}"
          cells = values.each_with_index.to_h { |v, i| [ i + 1, Sheet.num(v) ] }
          cells[total_col] = Sheet.sum_across(id, 1, n, values.sum(0.to_d))
          sheet.add(id, columns.first[:category_rows][category][index][0].name, cells)
          row_ids << id
        end
        totals = columns.map { |c| c[:category_totals][category] }
        all = totals + [ totals.sum(0.to_d) ]
        sheet.add("net_#{category}", "Net Cash from #{label}",
                  all_cols.zip(all).to_h { |col, v| [ col, row_ids.any? ? Sheet.sum_of(row_ids, col, v) : Sheet.num(v) ] }, kind: :total)
        net_ids << "net_#{category}"
      end

      changes = columns.map { |c| c[:net_change] }
      all_changes = changes + [ changes.sum(0.to_d) ]
      sheet.add("net_change", "Net Increase (Decrease) in Cash", all_cols.zip(all_changes).to_h { |col, v| [ col, Sheet.sum_of(net_ids, col, v) ] }, kind: :grand)

      beginning = columns.map { |c| c[:beginning_cash] } + [ columns.first[:beginning_cash] ]
      cells = all_cols.zip(beginning).to_h { |col, v| [ col, Sheet.num(v) ] }
      # The range's "beginning" is the first month's, not a sum of snapshots.
      cells[total_col] = Sheet.calc(beginning.last) { |ref| "=#{ref.('beginning', 1)}" }
      sheet.add("beginning", "Cash at Beginning of Period", cells)

      ending = columns.map { |c| c[:ending_cash] } + [ columns.last[:ending_cash] ]
      cells = all_cols.zip(ending).to_h { |col, v| [ col, Sheet.num(v) ] }
      cells[total_col] = Sheet.calc(ending.last) { |ref| "=#{ref.('ending', n)}" }
      sheet.add("ending", "Cash at End of Period", cells, kind: :parent)

      sheet.add("status", "Status", all_cols.to_h do |col|
        difference = (beginning[col - 1] + all_changes[col - 1] - ending[col - 1]).round(2)
        value = difference.zero? ? "Reconciled" : "Off by #{format('%.2f', difference)}"
        [ col, Sheet.calc(value, format: :text, tone: difference.zero? ? :good : :bad) do |ref|
          gap = "ROUND(#{ref.('beginning', col)}+#{ref.('net_change', col)}-#{ref.('ending', col)},2)"
          "=IF(#{gap}=0,\"Reconciled\",\"Off by \"&TEXT(#{gap},\"#,##0.00\"))"
        end ]
      end)
      sheet
    end
  end
end
