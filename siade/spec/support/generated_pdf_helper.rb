module GeneratedPDFHelper
  def generate_pdf(*pages)
    document = HexaPDF::Document.new
    pages.each { |lines| draw_lines(document.pages.add.canvas, lines) }
    document.write_to_string
  end

  private

  def draw_lines(canvas, lines)
    baseline = 800
    lines.each do |line|
      baseline -= 30 unless line[:same_line]
      canvas.font('Helvetica', size: line.fetch(:size, 10))
      canvas.text(line[:text], at: [line.fetch(:x, 50), baseline + line.fetch(:rise, 0)])
    end
  end
end

RSpec.configure { |config| config.include GeneratedPDFHelper, type: :extractor }
