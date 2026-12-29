require "write_xlsx"
require "stringio"

# Turns a ReportExport::Sheet into the bytes of an .xlsx file: real numbers
# (not text) with a money format, live formulas with their values cached,
# a frozen header row and account column, indented child accounts.
# Labels always go through write_string, so a payee/account name starting
# with = + - @ can never be interpreted as a formula.
module ReportExport
  class XlsxWriter
    MONEY = "#,##0.00;[Red]-#,##0.00".freeze
    PERCENT = "0%".freeze
    TONES = { good: "#16A34A", bad: "#DC2626", muted: "#6B7280" }.freeze

    def self.render(sheet)
      new(sheet).render
    end

    def initialize(sheet)
      @sheet = sheet
      @formats = {}
    end

    def render
      io = StringIO.new
      workbook = WriteXLSX.new(io)
      @workbook = workbook
      worksheet = workbook.add_worksheet(@sheet.name.gsub(/[\[\]:*?\/\\]/, " ")[0, 31])

      title_rows = @sheet.title_lines.size
      header_row = title_rows + 1
      first_data_row = header_row + 1
      row_numbers = {}
      @sheet.rows.each_with_index { |row, i| row_numbers[row.id] = first_data_row + i if row.id }
      ref = ->(id, col) { cell_name(row_numbers.fetch(id), col) }

      @sheet.title_lines.each_with_index do |line, i|
        worksheet.write_string(i, 0, line, format(bold: i.zero?, size: i.zero? ? 14 : 10, color: (i.zero? ? nil : :muted)))
      end
      @sheet.headers.each_with_index do |header, col|
        worksheet.write_string(header_row, col, header, format(bold: true, bottom: 1, align: col.zero? ? "left" : "right"))
      end

      @sheet.rows.each_with_index do |row, i|
        write_row(worksheet, first_data_row + i, row, ref)
      end

      worksheet.freeze_panes(first_data_row, 1)
      worksheet.set_column(0, 0, label_width)
      @sheet.headers.each_with_index.drop(1).each { |header, col| worksheet.set_column(col, col, [ header.size + 3, 16 ].max) }
      workbook.close
      io.string
    end

    private

    def write_row(worksheet, rownum, row, ref)
      bold = %i[parent total grand section].include?(row.kind)
      top = { total: 1, grand: 2 }[row.kind]
      band = row.kind == :section ? "#F3F4F6" : nil
      label_format = format(bold: bold, top: top, bg: band, indent: [ row.depth, 15 ].min, color: (row.kind == :note ? :muted : nil))
      worksheet.write_string(rownum, 0, row.label.to_s, label_format)

      (1...@sheet.headers.size).each do |col|
        cell = row.cells[col]
        cell_format = format(bold: bold, top: top, bg: band, num: number_format(cell), color: cell&.tone,
                             align: (%i[text percent].include?(cell&.format) ? "right" : nil))
        if cell.nil?
          worksheet.write_blank(rownum, col, cell_format) if top || band
        elsif cell.formula
          worksheet.write_formula(rownum, col, cell.formula.call(ref), cell_format, cell.value)
        elsif cell.format == :text
          worksheet.write_string(rownum, col, cell.value.to_s, cell_format)
        else
          worksheet.write_number(rownum, col, cell.value, cell_format)
        end
      end
    end

    def number_format(cell)
      return nil if cell.nil? || cell.format == :text

      cell.format == :percent ? PERCENT : MONEY
    end

    def format(bold: false, top: nil, bottom: nil, bg: nil, num: nil, color: nil, indent: nil, align: nil, size: nil)
      key = [ bold, top, bottom, bg, num, color, indent, align, size ]
      @formats[key] ||= begin
        props = { bold: bold ? 1 : 0 }
        props[:top] = top if top
        props[:bottom] = bottom if bottom
        props[:bg_color] = bg if bg
        props[:num_format] = num if num
        props[:color] = TONES.fetch(color) if color
        props[:indent] = indent if indent&.positive?
        props[:align] = align if align
        props[:size] = size if size
        @workbook.add_format(props)
      end
    end

    def label_width
      longest = @sheet.rows.map { |row| row.label.to_s.size + row.depth * 2 }.max.to_i
      [ [ longest + 3, 28 ].max, 60 ].min
    end

    # 0-based row/col => "B7"
    def cell_name(row, col)
      letters = +""
      n = col
      loop do
        letters.prepend((65 + n % 26).chr)
        n = n / 26 - 1
        break if n.negative?
      end
      "#{letters}#{row + 1}"
    end
  end
end
