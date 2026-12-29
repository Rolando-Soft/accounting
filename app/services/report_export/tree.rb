# Emits one account tree (parent-first, with depth) as sheet rows. A parent's
# cells are =SUM of its visible children's cells whenever that matches the
# rolled-up value, so editing a child in Excel recalculates its parents;
# otherwise (children hidden, or a stray figure) the plain number is kept.
module ReportExport
  module Tree
    module_function

    # rows:       [{ account:, depth: }]
    # values_for: ->(account) { [v1, v2, ...] } one number per value column
    # positions:  the sheet column each value goes in (default 1..n)
    # roots:      ->(row) { true } picks the rows a section total adds up
    # total_column: also add a =SUM across the value columns at the end
    # extra:      block(id, values, cells) adds more cells (variance, %...)
    # Returns the ids of the root rows that were emitted.
    def emit(sheet, prefix, rows:, values_for:, show_children: true, hide_zero: false, positions: nil,
             roots: ->(row) { row[:depth].zero? }, total_column: false, &extra)
      cache = {}
      fetch = ->(account) { cache[account.id] ||= values_for.call(account).map(&:to_d) }
      visible = rows.select do |row|
        (row[:depth].zero? || show_children) && !(hide_zero && fetch.(row[:account]).all?(&:zero?))
      end
      ids = visible.to_h { |row| [ row[:account].id, "#{prefix}_#{row[:account].id}" ] }

      visible.each do |row|
        account = row[:account]
        id = ids[account.id]
        values = fetch.(account)
        cols = positions || (1..values.size).to_a
        children = visible.select { |child| child[:account].parent_id == account.id }
        child_ids = children.map { |child| ids[child[:account].id] }
        matches = children.any? && values.each_index.all? { |i| (children.sum(0.to_d) { |child| fetch.(child[:account])[i] } - values[i]).abs < 0.005 }

        cells = {}
        values.each_with_index do |value, i|
          cells[cols[i]] = matches ? Sheet.sum_of(child_ids, cols[i], value) : Sheet.num(value)
        end
        cells[cols.last + 1] = Sheet.sum_across(id, cols.first, cols.last, values.sum(0.to_d)) if total_column
        extra&.call(id, values, cells)
        sheet.add(id, account.name, cells, kind: children.any? ? :parent : :line, depth: row[:depth])
      end
      visible.select { |row| roots.call(row) }.map { |row| ids[row[:account].id] }
    end
  end
end
