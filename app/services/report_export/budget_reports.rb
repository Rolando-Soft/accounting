module ReportExport
  # Budget vs. Actual, Budget Progress and Budget Forecast. `sections` is the
  # controller's @sections: [{ type:, label:, totals: { metric => n },
  # rows: [{ account:, depth:, values: { metric => n } }] }].
  module BudgetReports
    module_function

    def vs_actual(sections:, show_children:, hide_zero:, range_text:, year_stem:, workspace:)
      sheet = Sheet.new(
        name: "Budget vs Actual",
        title_lines: ReportExport.title_lines("Budget vs. Actual", workspace, range_text),
        headers: [ "Account", "Budget", "Actual", "Variance (actual − budget)", "% of budget" ],
        filename: ReportExport.filename("budget-vs-actual", year_stem, workspace.name)
      )
      sections.each do |section|
        type = section[:type]
        sheet.section(section[:label])
        roots = emit(sheet, section, %i[budget actual], show_children, hide_zero) do |id, (budget, actual), cells|
          cells[3] = Sheet.diff([ id, 2 ], [ id, 1 ], actual - budget, tone: Sheet.tone_for(type, actual - budget))
          cells[4] = percent_cell(id, 2, 1, actual, budget)
        end
        budget, actual = section[:totals].values_at(:budget, :actual)
        id = "total_#{type}"
        sheet.add(id, "Total #{section[:label]}", {
          1 => total_cell(roots, 1, budget), 2 => total_cell(roots, 2, actual),
          3 => Sheet.diff([ id, 2 ], [ id, 1 ], actual - budget, tone: Sheet.tone_for(type, actual - budget)),
          4 => percent_cell(id, 2, 1, actual, budget)
        }, kind: :total)
      end

      income, expense = sections.first[:totals], sections.second[:totals]
      outflow = sections.drop(2)
      net = { budget: income[:budget] - expense[:budget], actual: income[:actual] - expense[:actual] }
      sheet.add("net", "Net (Income − Expense)", {
        1 => net_cell("total_income", "total_expense", 1, net[:budget]),
        2 => net_cell("total_income", "total_expense", 2, net[:actual]),
        3 => Sheet.diff([ "net", 2 ], [ "net", 1 ], net[:actual] - net[:budget], tone: Sheet.tone_for("income", net[:actual] - net[:budget]))
      }, kind: :grand)
      left = { budget: net[:budget] - outflow.sum(0.to_d) { |s| s[:totals][:budget] }, actual: net[:actual] - outflow.sum(0.to_d) { |s| s[:totals][:actual] } }
      sheet.add("left", "Left after debt payments and savings", {
        1 => left_cell(outflow, 1, left[:budget]), 2 => left_cell(outflow, 2, left[:actual]),
        3 => Sheet.diff([ "left", 2 ], [ "left", 1 ], left[:actual] - left[:budget], tone: Sheet.tone_for("income", left[:actual] - left[:budget]))
      }, kind: :total)
      sheet
    end

    def progress(sections:, show_children:, hide_zero:, year:, workspace:)
      sheet = Sheet.new(
        name: "Budget Progress",
        title_lines: ReportExport.title_lines("Budget Progress", workspace, "Year #{year}"),
        headers: [ "Account", "Annual budget", "Actual", "Remaining", "% used" ],
        filename: ReportExport.filename("budget-progress", year, workspace.name)
      )
      sections.each do |section|
        outflow = !BudgetHelper::HIGHER_IS_BETTER.include?(section[:type])
        sheet.section(section[:label])
        emit(sheet, section, %i[budget actual], show_children, hide_zero) do |id, (budget, actual), cells|
          remaining = budget - actual
          cells[3] = Sheet.diff([ id, 1 ], [ id, 2 ], remaining, tone: (:bad if outflow && remaining.negative?))
          value = budget.zero? ? (actual.zero? ? "—" : "No budget") : (actual / budget).to_f
          cells[4] = Sheet.calc(value, format: :percent) do |ref|
            "=IF(#{ref.(id, 1)}=0,IF(#{ref.(id, 2)}=0,\"—\",\"No budget\"),#{ref.(id, 2)}/#{ref.(id, 1)})"
          end
        end
      end
      sheet
    end

    def forecast(sections:, show_children:, hide_zero:, year:, workspace:)
      sheet = Sheet.new(
        name: "Budget Forecast",
        title_lines: ReportExport.title_lines("Budget Forecast", workspace, "Year #{year}"),
        headers: [ "Account", "Annual budget", "Actual to date", "Still expected", "Projected year-end", "Vs. budget" ],
        filename: ReportExport.filename("budget-forecast", year, workspace.name)
      )
      sections.each do |section|
        type = section[:type]
        sheet.section(section[:label])
        roots = emit(sheet, section, %i[budget to_date projected], show_children, hide_zero, positions: [ 1, 2, 4 ]) do |id, (budget, to_date, projected), cells|
          forecast_cells(cells, id, budget, to_date, projected, type)
        end
        budget, to_date, projected = section[:totals].values_at(:budget, :to_date, :projected)
        id = "total_#{type}"
        cells = { 1 => total_cell(roots, 1, budget), 2 => total_cell(roots, 2, to_date), 4 => total_cell(roots, 4, projected) }
        forecast_cells(cells, id, budget, to_date, projected, type)
        sheet.add(id, "Total #{section[:label]}", cells, kind: :total)
      end

      income, expense = sections.first[:totals], sections.second[:totals]
      outflow = sections.drop(2)
      net = %i[budget to_date projected].index_with { |k| income[k] - expense[k] }
      cells = { 1 => net_cell("total_income", "total_expense", 1, net[:budget]),
                2 => net_cell("total_income", "total_expense", 2, net[:to_date]),
                4 => net_cell("total_income", "total_expense", 4, net[:projected]) }
      forecast_cells(cells, "net", net[:budget], net[:to_date], net[:projected], "income")
      sheet.add("net", "Net (Income − Expense)", cells, kind: :grand)
      left = %i[budget to_date projected].index_with { |k| net[k] - outflow.sum(0.to_d) { |s| s[:totals][k] } }
      cells = { 1 => left_cell(outflow, 1, left[:budget]), 2 => left_cell(outflow, 2, left[:to_date]), 4 => left_cell(outflow, 4, left[:projected]) }
      forecast_cells(cells, "left", left[:budget], left[:to_date], left[:projected], "income")
      sheet.add("left", "Left after debt payments and savings", cells, kind: :total)
      sheet
    end

    # --- helpers ---

    def emit(sheet, section, metrics, show_children, hide_zero, positions: nil, &extra)
      by_account = section[:rows].to_h { |row| [ row[:account].id, row[:values].values_at(*metrics) ] }
      Tree.emit(sheet, section[:type], rows: section[:rows], show_children: show_children, hide_zero: hide_zero, positions: positions,
                values_for: ->(account) { by_account[account.id] }, &extra)
    end

    def total_cell(roots, col, value)
      roots.any? ? Sheet.sum_of(roots, col, value) : Sheet.num(value)
    end

    def net_cell(income_id, expense_id, col, value)
      Sheet.diff([ income_id, col ], [ expense_id, col ], value)
    end

    # Net minus each outflow section's total (debt payments, savings).
    def left_cell(outflow_sections, col, value)
      Sheet.calc(value) do |ref|
        "=#{ref.('net', col)}#{outflow_sections.map { |s| "-#{ref.("total_#{s[:type]}", col)}" }.join}"
      end
    end

    def percent_cell(id, actual_col, budget_col, actual, budget)
      value = budget.zero? ? "—" : (actual / budget).to_f
      Sheet.calc(value, format: :percent) { |ref| "=IF(#{ref.(id, budget_col)}=0,\"—\",#{ref.(id, actual_col)}/#{ref.(id, budget_col)})" }
    end

    # Forecast's derived columns: 3 = projected − to date, 5 = projected − budget.
    def forecast_cells(cells, id, budget, to_date, projected, type)
      cells[3] = Sheet.diff([ id, 4 ], [ id, 2 ], projected - to_date)
      cells[5] = Sheet.diff([ id, 4 ], [ id, 1 ], projected - budget, tone: Sheet.tone_for(type, projected - budget))
      cells
    end
  end
end
