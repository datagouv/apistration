class DGFIP::TVA::MakeRequest < MakeRequest::Get
  BASE_URL = 'https://tabular-api.data.gouv.fr'.freeze
  RESOURCE_ID = '5199cd40-0e9c-4a24-8ba3-c2365999b2aa'.freeze
  CACHE_BUSTING_FIRST_DATE = Date.new(1000, 1, 1)
  CACHE_BUSTING_DATES_COUNT = 300_000
  CACHE_BUSTING_PERIOD_IN_SECONDS = 1.hour.to_i

  def self.cache_busting_date(period_in_seconds: CACHE_BUSTING_PERIOD_IN_SECONDS)
    bucket = Time.now.to_i / period_in_seconds

    (CACHE_BUSTING_FIRST_DATE + (bucket % CACHE_BUSTING_DATES_COUNT)).iso8601
  end

  protected

  def mocking_params
    context.params
  end

  def request_uri
    URI("#{BASE_URL}/api/resources/#{RESOURCE_ID}/data/")
  end

  def request_params
    {
      vat_no__in: candidates_without_fr.join(','),
      page_size: candidates_without_fr.size,
      issued_date__greater: self.class.cache_busting_date
    }
  end

  private

  def candidates_without_fr
    context.tva_number_candidates.map { |candidate| candidate.delete_prefix('FR') }
  end
end
