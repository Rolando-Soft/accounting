module ReportExport
  module IncomeStatement
    module_function

    # columns: ReportsController#income_statement's @columns (each has :label,
    # :from, :to, :rollups, :total_income, :total_expense, :net_income)
    def sheet(columns:, trees:, show_children:, hide_zero:, workspace:)
      n = columns.size
      total_col = n + 1
      sheet = Sheet.new(
        name: "Income Statement",
        title_lines: ReportExport.title_lines("Income Statement", workspace, "#{columns.first[:from].strftime('%b %-d, %Y')} – #{columns.last[:to].strftime('%b %-d, %Y')}"),
        headers: [ "Account", *columns.map { |c| c[:label] }, "Total" ],
        filename: ReportExport.filename("income-statement", columns.first[:from].strftime("%Y-%m"), "to", columns.last[:to].strftime("%Y-%m"), workspace.name)
      )

      [ [ "income", "Income", :total_income ], [ "expense", "Expense", :total_expense ] ].each do |type, label, key|
        sheet.section(label)
        roots = Tree.emit(sheet, type, rows: trees[type], show_children: show_children, hide_zero: hide_zero, total_column: true,
                          values_for: ->(account) { columns.map { |c| c[:rollups][type][account.id] } })
        totals = columns.map { |c| c[key] }
        cells = totals.each_with_index.to_h { |v, i| [ i + 1, roots.any? ? Sheet.sum_of(roots, i + 1, v) : Sheet.num(v) ] }
        cells[total_col] = roots.any? ? Sheet.sum_of(roots, total_col, totals.sum(0.to_d)) : Sheet.num(totals.sum(0.to_d))
        sheet.add("total_#{type}", "Total #{label}", cells, kind: :total)
      end

      nets = columns.map { |c| c[:net_income] }
      cells = nets.each_with_index.to_h do |v, i|
        [ i + 1, Sheet.diff([ "total_income", i + 1 ], [ "total_expense", i + 1 ], v, tone: v.negative? ? :bad : :good) ]
      end
      total_net = nets.sum(0.to_d)
      cells[total_col] = Sheet.diff([ "total_income", total_col ], [ "total_expense", total_col ], total_net, tone: total_net.negative? ? :bad : :good)
      sheet.add("net", "Net Income", cells, kind: :grand)
      sheet
    end
  end
end
