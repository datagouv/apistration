require 'csv'

class DailyCapReport
  HEADERS = %w[day discriminator datapass_id scope limit count would_block].freeze
  UUID_FORMAT = /\A\h{8}-\h{4}-\h{4}-\h{4}-\h{12}\z/

  def initialize(day, counter: DailyCapCounter.new(DailyCapCounter.report_client))
    @day = day
    @counter = counter
  end

  def rows
    crossings = @counter.crossings(@day)
    datapass_ids = datapass_ids_of(crossings.pluck(:discriminator))

    crossings.map { |crossing| row(crossing, datapass_ids) }.sort_by { |row| -row[:would_block].to_i }
  end

  def to_csv
    CSV.generate do |csv|
      csv << HEADERS
      rows.each { |row| csv << row.values_at(*HEADERS.map(&:to_sym)) }
    end
  end

  private

  def row(crossing, datapass_ids)
    crossing.merge(
      day: @day.iso8601,
      datapass_id: datapass_ids[crossing[:discriminator]],
      would_block: crossing[:count] && [crossing[:count] - crossing[:limit], 0].max
    )
  end

  def datapass_ids_of(discriminators)
    AuthorizationRequest.where(id: discriminators.grep(UUID_FORMAT)).pluck(:id, :external_id).to_h
  end
end
