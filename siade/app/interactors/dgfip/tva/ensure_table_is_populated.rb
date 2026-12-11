class DGFIP::TVA::EnsureTableIsPopulated < ApplicationInteractor
  raises DGFIPTVAError, kind: :empty_table

  POPULATED_CACHE_KEY = 'dgfip_tva_table_populated'.freeze
  POPULATED_CACHE_TTL = 1.minute
  PROBE_TIMEOUT_IN_SECONDS = 3
  PROBE_CACHE_BUSTING_PERIOD_IN_SECONDS = 1.minute.to_i

  def call
    return if use_mocked_data?
    return unless empty_filtered_response?
    return unless table_empty?

    context.errors << DGFIPTVAError.new(:empty_table)
    context.fail!
  end

  private

  def empty_filtered_response?
    context.response.code == '200' &&
      JSON.parse(context.response.body, symbolize_names: true) in { data: [] }
  rescue JSON::ParserError
    false
  end

  def table_empty?
    return false if Rails.cache.read(POPULATED_CACHE_KEY)

    table_size = probe_table_size
    Rails.cache.write(POPULATED_CACHE_KEY, true, expires_in: POPULATED_CACHE_TTL) if table_size&.positive?

    table_size&.zero?
  end

  def probe_table_size
    response = probe_response
    return track_failed_probe("HTTP #{response.code}") unless response.code == '200'

    JSON.parse(response.body, symbolize_names: true) => { meta: { total: Integer => total } }
    total
  rescue StandardError => e
    track_failed_probe(e.class.name)
  end

  def track_failed_probe(reason)
    MonitoringService.instance.track(
      'warning',
      "[DGFIP - TVA] Empty table check failed (#{reason}): answering the not found without knowing whether the table is empty",
      fingerprint: ['dgfip_tva_empty_table_check_failed']
    )

    nil
  end

  def probe_response
    uri = probe_uri

    Net::HTTP.start(uri.host, uri.port, use_ssl: true, open_timeout: PROBE_TIMEOUT_IN_SECONDS, read_timeout: PROBE_TIMEOUT_IN_SECONDS) do |http|
      http.get(uri.request_uri)
    end
  end

  def probe_cache_busting_date
    DGFIP::TVA::MakeRequest.cache_busting_date(period_in_seconds: PROBE_CACHE_BUSTING_PERIOD_IN_SECONDS)
  end

  def probe_uri
    URI("#{DGFIP::TVA::MakeRequest::BASE_URL}/api/resources/#{DGFIP::TVA::MakeRequest::RESOURCE_ID}/data/").tap do |uri|
      uri.query = URI.encode_www_form(page_size: 1, issued_date__greater: probe_cache_busting_date)
    end
  end
end
