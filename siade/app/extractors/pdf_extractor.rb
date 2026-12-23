class PDFExtractor
  class InvalidFile < StandardError; end

  attr_reader :pdf_content

  def initialize(pdf_content)
    @pdf_content = pdf_content
  end

  def self.initialize_with_reader(pdf_reader)
    instance = new(nil)
    instance.instance_variable_set(:@pdf_reader, pdf_reader)
    instance
  end

  def perform
    extract
  rescue PDF::Reader::MalformedPDFError
    raise InvalidFile
  rescue NoMethodError => e
    raise InvalidFile if raised_by_pdf_reader?(e)

    raise
  end

  protected

  def extract
    raise NotImplementedError
  end

  def pages
    @pages ||= pdf_reader.pages
  end

  def first_page_with_text
    @first_page_with_text ||= pages.find { |page| page_text(page).present? } || pages.first
  end

  def page_text(page)
    page.text(unicode_scripts: false)
  end

  def page_lines(page)
    page_text(page).dup.force_encoding('UTF-8').split("\n").reject(&:empty?)
  end

  def label_pattern(label)
    Regexp.union([label, windows_label_read_as_mac_roman(label)].map { |form| spacing_tolerant_pattern(form) })
  end

  private

  def spacing_tolerant_pattern(text)
    Regexp.new(text.split.map { |word| Regexp.escape(word) }.join(' +'))
  end

  def windows_label_read_as_mac_roman(label)
    label.encode('Windows-1252').force_encoding('macRoman').encode('UTF-8')
  end

  def raised_by_pdf_reader?(error)
    error.backtrace_locations.first.path.start_with?(Gem.loaded_specs['pdf-reader'].full_gem_path)
  end

  def pdf_reader
    @pdf_reader ||= PDF::Reader.new(StringIO.new(pdf_content))
  end
end
