# Excel exports of the columnar reports. Each report module builds a
# ReportExport::Sheet from the numbers the controller already computed for
# the on-screen report (never a second calculation), and XlsxWriter turns it
# into a file. See ReportsController#send_xlsx.
module ReportExport
  module_function

  def filename(report, *parts)
    stem = [ report, *parts ].compact.map { |part| part.to_s.parameterize }.reject(&:empty?).join("_")
    "#{stem}.xlsx"
  end

  def title_lines(title, workspace, *lines)
    [ title, "Workspace: #{workspace.name}", *lines.compact, "Exported #{Date.current.strftime('%b %-d, %Y')}" ]
  end

  def month_span(columns)
    "#{columns.first[0].strftime('%b %-d, %Y')} – #{columns.last[1].strftime('%b %-d, %Y')}"
  end
end
