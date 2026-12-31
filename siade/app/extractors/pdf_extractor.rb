class PDFExtractor
  class InvalidFile < StandardError; end
  class ExtractionTimeout < InvalidFile; end

  MAX_DURATION_IN_SECONDS = 60

  attr_reader :pdf_content

  def initialize(pdf_content)
    @pdf_content = pdf_content
  end

  def self.initialize_with_reader(pdf_reader, page_texts: {})
    instance = new(nil)
    instance.instance_variable_set(:@pdf_reader, pdf_reader)
    instance.instance_variable_set(:@page_texts, page_texts)
    instance
  end

  def perform
    Timeout.timeout(MAX_DURATION_IN_SECONDS) { extract }
  rescue Timeout::Error
    extraction_timeout!
  rescue PDF::Reader::MalformedPDFError => e
    extraction_timeout! if interrupted_by_timeout?(e)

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
    page_texts[page.number] ||= page.text(unicode_scripts: false)
  end

  def page_texts
    @page_texts ||= {}
  end

  def page_lines(page)
    page_text(page).dup.force_encoding('UTF-8').split("\n").reject(&:empty?)
  end

  def label_pattern(label)
    Regexp.union([label, windows_label_read_as_mac_roman(label)].map { |form| spacing_tolerant_pattern(form) })
  end

  private

  def extraction_timeout!
    track_timeout

    raise ExtractionTimeout
  end

  def interrupted_by_timeout?(error)
    error.cause in Timeout::ExitException
  end

  def track_timeout
    MonitoringService.instance.track_with_added_context(
      'error',
      '[PDF] Text extraction timed out',
      { extractor: self.class.name, max_duration_in_seconds: MAX_DURATION_IN_SECONDS },
      fingerprint: ['pdf-extraction-timeout', self.class.name]
    )
  end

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
