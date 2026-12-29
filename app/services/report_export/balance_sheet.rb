module ReportExport
  module BalanceSheet
    module_function

    # columns: @columns from ReportsController#balance_sheet (:as_of, :rollups,
    # :total_assets, :total_liabilities, :current_earnings, :total_equity)
    def sheet(columns:, trees:, show_children:, hide_zero:, workspace:)
      sheet = Sheet.new(
        name: "Balance Sheet",
        title_lines: ReportExport.title_lines("Balance Sheet", workspace, "As of #{columns.map { |c| c[:as_of].strftime('%b %-d, %Y') }.join(' · ')}"),
        headers: [ "Account", *columns.map { |c| c[:as_of].strftime("%b %-d, %Y") } ],
        filename: ReportExport.filename("balance-sheet", columns.first[:as_of].iso8601, workspace.name)
      )
      cols = (1..columns.size).to_a

      [ [ "asset", "Assets", :total_assets ], [ "liability", "Liabilities", :total_liabilities ], [ "equity", "Equity", :total_equity ] ].each do |type, label, key|
        sheet.section(label)
        roots = Tree.emit(sheet, type, rows: trees[type], show_children: show_children, hide_zero: hide_zero,
                          values_for: ->(account) { columns.map { |c| c[:rollups][type][account.id] } })
        part_ids = roots.dup
        if type == "equity"
          earnings = columns.map { |c| c[:current_earnings] }
          sheet.add("current_earnings", "Current Earnings (net income to date)", cols.zip(earnings).to_h { |col, v| [ col, Sheet.num(v) ] })
          part_ids << "current_earnings"
        end
        totals = columns.map { |c| c[key] }
        sheet.add("total_#{type}", "Total #{label}", cols.zip(totals).to_h { |col, v| [ col, part_ids.any? ? Sheet.sum_of(part_ids, col, v) : Sheet.num(v) ] }, kind: :total)
      end

      combined = columns.map { |c| c[:total_liabilities] + c[:total_equity] }
      sheet.add("liab_equity", "Liabilities + Equity", cols.zip(combined).to_h do |col, v|
        [ col, Sheet.calc(v) { |ref| "=#{ref.('total_liability', col)}+#{ref.('total_equity', col)}" } ]
      end, kind: :grand)

      sheet.add("status", "Status", cols.each_with_index.to_h do |col, i|
        difference = (columns[i][:total_assets] - combined[i]).round(2)
        value = difference.zero? ? "Balanced" : "Off by #{format('%.2f', difference)}"
        [ col, Sheet.calc(value, format: :text, tone: difference.zero? ? :good : :bad) do |ref|
          gap = "ROUND(#{ref.('total_asset', col)}-#{ref.('liab_equity', col)},2)"
          "=IF(#{gap}=0,\"Balanced\",\"Off by \"&TEXT(#{gap},\"#,##0.00\"))"
        end ]
      end)
      sheet
    end
  end
end
