require 'csv'

class EditorDelegationImport::CsvFile
  class Invalid < StandardError; end

  BOM = [0xFEFF].pack('U').freeze
  SEPARATORS = [';', ','].freeze

  def self.parse(content)
    new(content).rows
  end

  def initialize(content)
    @content = utf8(content.to_s.b).delete_prefix(BOM)
  end

  def rows
    table.map { |row| row.to_h.transform_values { |value| value&.strip.presence } }
  end

  private

  def table
    CSV.parse(@content, headers: true, col_sep: separator, header_converters: ->(header) { header.to_s.strip.downcase.presence })
      .tap { |parsed| refuse_duplicate_columns(parsed.headers) }
  rescue CSV::MalformedCSVError => e
    raise Invalid, e.message
  end

  def refuse_duplicate_columns(headers)
    duplicates = headers.compact.tally.select { |_, count| count > 1 }.keys
    raise Invalid, I18n.t('editor_delegation_import.errors.duplicate_columns', columns: duplicates.join(', ')) if duplicates.any?
  end

  def utf8(bytes)
    utf8 = bytes.dup.force_encoding(Encoding::UTF_8)
    utf8.valid_encoding? ? utf8 : bytes.encode(Encoding::UTF_8, Encoding::Windows_1252)
  rescue EncodingError
    raise Invalid, I18n.t('editor_delegation_import.errors.unknown_encoding')
  end

  def separator
    header = @content.lines.first.to_s
    SEPARATORS.max_by { |candidate| header.count(candidate) }
  end
end
