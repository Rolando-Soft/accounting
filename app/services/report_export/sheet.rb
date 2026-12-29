# A plain description of one worksheet — title lines, a header row, then
# rows of cells — that knows nothing about Excel. XlsxWriter turns it into a
# file; a CSV writer could consume the same thing later.
#
# Cells are either a plain value or a formula. A formula cell keeps the value
# it should show (so previewers that don't recalculate still display
# numbers) plus a block that builds the formula text given `ref`, a
# lambda: ref.(row_id, column_index) => "B7". Column 0 is the label.
module ReportExport
  class Sheet
    Cell = Struct.new(:value, :formula, :format, :tone, keyword_init: true)
    Row = Struct.new(:id, :kind, :label, :depth, :cells, keyword_init: true)

    # kinds: :section (heading band), :line, :parent (bold, has children),
    # :total (bold, rule above), :grand (bold, heavy rule above)
    attr_reader :name, :title_lines, :headers, :rows, :filename

    def initialize(name:, title_lines:, headers:, filename:)
      @name = name
      @title_lines = title_lines
      @headers = headers
      @filename = filename
      @rows = []
    end

    def section(label)
      @rows << Row.new(kind: :section, label: label, depth: 0, cells: {})
    end

    def note(label)
      @rows << Row.new(kind: :note, label: label, depth: 0, cells: {})
    end

    # cells: { column_index => Cell }
    def add(id, label, cells, kind: :line, depth: 0)
      @rows << Row.new(id: id, kind: kind, label: label, depth: depth, cells: cells)
    end

    def self.num(value, tone: nil, format: :money)
      Cell.new(value: value.to_f, format: format, tone: tone)
    end

    def self.text(value, tone: nil)
      Cell.new(value: value.to_s, format: :text, tone: tone)
    end

    def self.calc(value, tone: nil, format: :money, &formula)
      Cell.new(value: value.is_a?(String) ? value : value.to_f, formula: formula, format: format, tone: tone)
    end

    # =SUM(B3,B7,B9) over the same column of several rows.
    def self.sum_of(ids, col, value, tone: nil, format: :money)
      calc(value, tone: tone, format: format) { |ref| "=SUM(#{ids.map { |id| ref.(id, col) }.join(',')})" }
    end

    # =SUM(B3:D3) across a row's own columns.
    def self.sum_across(id, first, last, value)
      calc(value) { |ref| "=SUM(#{ref.(id, first)}:#{ref.(id, last)})" }
    end

    # =C3-B3 style difference of two [row_id, col] cells.
    def self.diff(left, right, value, tone: nil)
      calc(value, tone: tone) { |ref| "=#{ref.(*left)}-#{ref.(*right)}" }
    end

    def self.tone_for(type, variance)
      return nil if variance.to_d.round(2).zero?

      favorable = BudgetHelper::HIGHER_IS_BETTER.include?(type) ? variance.positive? : variance.negative?
      favorable ? :good : :bad
    end
  end
end
