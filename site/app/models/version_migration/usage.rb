class VersionMigration::Usage
  SLICE = 30.days
  SLICES_COUNT = 3
  WINDOW = SLICE * SLICES_COUNT
  FRESHNESS = 24.hours
  FAILURE_MEMORY = 1.hour
  CACHE_NAMESPACE = 'version_migration_usage'.freeze

  Result = Data.define(:computed_at, :calls, :france_connect_services)
  FranceConnectService = Data.define(:name, :total)
  Calls = Data.define(:total, :last_at, :editor_ids) do
    def +(other)
      with(total: total + other.total, last_at: [last_at, other.last_at].max, editor_ids: editor_ids | other.editor_ids)
    end
  end

  def initialize(api, versions)
    @api = api
    @versions = versions
  end

  def result
    stored = read(:result)
    return if stored.nil? || stored[:computed_at] < FRESHNESS.ago

    Result.new(
      computed_at: stored[:computed_at],
      calls: stored[:calls].transform_values { |by_uid| by_uid.transform_values { |values| Calls.new(*values) } },
      france_connect_services: stored[:france_connect_services].map { |values| FranceConnectService.new(*values) }
    )
  end

  def failed?
    read(:failure).present?
  end

  def fail!
    write(:failure, true, FAILURE_MEMORY)
  end

  def forget_failure!
    Rails.cache.delete(cache_key(:failure), namespace: CACHE_NAMESPACE)
  end

  def compute
    computed_at = Time.current
    france_connect_rows, rows = rows_until(computed_at).partition(&:france_connect_client_id)

    write(:result, { computed_at:, calls: calls(rows), france_connect_services: france_connect_services(france_connect_rows) }, FRESHNESS)
  end

  private

  def rows_until(computed_at)
    periods_until(computed_at).flat_map { |period| Admin::VersionUsageQuery.new(@versions, period).rows }
  end

  def calls(rows)
    rows.group_by(&:authorization_request_id).transform_values { |caller_rows| calls_by_version(caller_rows) }
  end

  def france_connect_services(rows)
    rows
      .select { |row| @versions.old.include?(version_of(row)) }
      .group_by(&:france_connect_client_id)
      .map { |client_id, service_rows| [service_name(service_rows) || client_id, service_rows.sum(&:total)] }
      .sort_by { |name, total| [-total, name] }
  end

  def service_name(rows)
    rows.filter_map(&:france_connect_client_name).first
  end

  def periods_until(computed_at)
    Array.new(SLICES_COUNT) { |index| (computed_at - (SLICE * (index + 1)))...(computed_at - (SLICE * index)) }
  end

  def calls_by_version(rows)
    rows
      .group_by { |row| version_of(row)&.uid }
      .except(nil)
      .transform_values { |version_rows| version_rows.map { |row| Calls.new(total: row.total, last_at: row.last_call_at, editor_ids: [row.editor_id]) }.reduce(:+).deconstruct_keys(nil).values }
  end

  def version_of(row)
    @versions.matching(row.controller, row.api_version)
  end

  def read(kind)
    Rails.cache.read(cache_key(kind), namespace: CACHE_NAMESPACE)
  end

  def write(kind, value, expires_in)
    Rails.cache.write(cache_key(kind), value, namespace: CACHE_NAMESPACE, expires_in:)
  end

  def cache_key(kind)
    [@api, @versions.uid, @versions.fingerprint, kind]
  end
end
