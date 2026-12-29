require "zip"
require "nokogiri"

# Minimal .xlsx reader for tests: { "B5" => { value:, formula: } } for the
# first worksheet, enough to assert on exported numbers and formulas.
class XlsxReader
  Cell = Struct.new(:value, :formula)

  def initialize(bytes)
    @cells = {}
    Zip::File.open_buffer(StringIO.new(bytes)) do |zip|
      strings = []
      if (shared = zip.find_entry("xl/sharedStrings.xml"))
        strings = Nokogiri::XML(shared.get_input_stream.read).remove_namespaces!.xpath("//si").map { |si| si.xpath(".//t").map(&:text).join }
      end
      sheet = Nokogiri::XML(zip.find_entry("xl/worksheets/sheet1.xml").get_input_stream.read).remove_namespaces!
      sheet.xpath("//c").each do |c|
        raw = c.at_xpath("v")&.text
        inline = c.at_xpath("is")&.xpath(".//t")&.map(&:text)&.join
        value = case c["t"]
        when "s" then strings[raw.to_i]
        when "str" then raw
        else inline || (raw && raw.to_f)
        end
        @cells[c["r"]] = Cell.new(value, c.at_xpath("f")&.text)
      end
    end
  end

  def [](ref)
    @cells[ref]
  end

  def value(ref)
    @cells[ref]&.value
  end

  def formula(ref)
    @cells[ref]&.formula
  end

  # [row, label] pairs of column A, to find a row by its label.
  def row_of(label)
    @cells.find { |ref, cell| ref.start_with?("A") && cell.value == label }&.first&.delete("A-Z")&.to_i
  end
end
