require 'csv'

class BCN::Import
  class Refused < StandardError; end

  MAX_LOST_CODES_RATIO = 0.05
  BOM = "\uFEFF".freeze

  Report = Data.define(:table, :previous, :current, :omitted_codes) do
    def added_codes = current.keys - previous.keys
    def removed_codes = previous.keys - current.keys
    def changed_codes = (current.keys & previous.keys).reject { |code| current[code] == previous[code] }

    def to_s
      [summary, *details].join("\n")
    end

    private

    def summary
      "#{table}: #{current.size} codes, #{previous.size} before (+#{added_codes.size} -#{removed_codes.size} ~#{changed_codes.size})"
    end

    def details
      return ['First import: no added code listed', *omitted_lines] if previous.empty?

      added_lines + removed_lines + changed_lines + omitted_lines
    end

    def added_lines = added_codes.map { |code| "+ #{code} #{current[code]}" }
    def removed_lines = removed_codes.map { |code| "- #{code} #{previous[code]}" }
    def changed_lines = changed_codes.map { |code| "~ #{code} #{previous[code]} => #{current[code]}" }
    def omitted_lines = omitted_codes.map { |code| "! #{code} omitted: several libelles in the export" }
  end

  def initialize(table_name, export, directory: BCN::Table::DIRECTORY)
    @table = BCN::Table.new(table_name, directory:)
    @export = export.dup.force_encoding(Encoding::UTF_8).delete_prefix(BOM)
  end

  def call
    previous = @table.path.exist? ? @table.libelles : {}
    exported = exported_libelles
    current = exported.compact
    refuse_truncated_export!(previous, current)
    write(current)
    Report.new(table: @table.name, previous:, current:, omitted_codes: exported.keys - current.keys)
  end

  private

  def exported_libelles
    headers, *records = CSV.parse(@export, col_sep: separator)
    refuse_invalid_headers!(headers.to_a)
    entries = records.each.with_index(1).map { |fields, number| entry(headers, fields, number) }
    libelles_by_code(entries).sort.to_h
  end

  def entry(headers, fields, number)
    refuse!("record #{number} has #{fields.size} fields, the header has #{headers.size}") if fields.size != headers.size

    row = headers.zip(fields).to_h
    code = row[@table.code_column]
    refuse!("record #{number} has a blank code") if code.blank?

    libelle = libelle(row)
    refuse!("code #{code} has a blank libelle") if libelle.blank?

    [code, libelle]
  end

  def libelles_by_code(entries)
    entries.group_by(&:first).to_h do |code, code_entries|
      [code, single_libelle(code, code_entries.map(&:last))]
    end
  end

  def single_libelle(code, libelles)
    distinct = libelles.uniq
    return distinct.first if distinct.one?
    return if @table.ambiguous_codes.include?(code)

    refuse!("code #{code} appears #{libelles.size} times with different libelles: #{distinct.join(' | ')}")
  end

  def libelle(row)
    row.values_at(*@table.libelle_columns).compact_blank.join(' - ').squeeze(' ').strip
  end

  def separator
    header = @export.lines.first.to_s
    header.count(';') > header.count(',') ? ';' : ','
  end

  def refuse_invalid_headers!(headers)
    columns = [@table.code_column, *@table.libelle_columns]
    missing = columns - headers
    refuse!("export lacks column(s) #{missing.join(', ')}, found #{headers.join(', ')}") if missing.any?

    repeated = columns.select { |column| headers.count(column) > 1 }
    refuse!("export repeats column(s) #{repeated.join(', ')}") if repeated.any?
  end

  def refuse_truncated_export!(previous, current)
    lost = (previous.keys - current.keys).size
    return if lost <= previous.size * MAX_LOST_CODES_RATIO

    refuse!("export loses #{lost} of #{previous.size} committed codes (more than #{(MAX_LOST_CODES_RATIO * 100).to_i}%), it looks truncated")
  end

  def refuse!(reason)
    raise Refused, "#{@table.name}: #{reason}"
  end

  def write(libelles)
    CSV.open(@table.path, 'w') do |csv|
      csv << %w[code libelle]
      libelles.each { |code, libelle| csv << [code, libelle] }
    end
  end
end
