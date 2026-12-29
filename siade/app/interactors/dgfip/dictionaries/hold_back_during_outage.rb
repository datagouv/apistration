class DGFIP::Dictionaries::HoldBackDuringOutage < ApplicationInteractor
  include ResourceHelpers

  YEAR_REFUSAL_CODES = %w[204 400 404 422].freeze

  def call
    return unless DGFIP::DictionariesBackoff.holding_back?

    context.errors << ProviderUnavailable.new(context.provider_name)
    context.fail!
  end

  def rollback
    return if dictionary_received? || only_year_unavailable?

    DGFIP::DictionariesBackoff.hold_back!
    track_outage
  end

  private

  def dictionary_received?
    context.cacheable
  end

  def only_year_unavailable?
    context.token.present? &&
      context.errors.any?(ProviderUnknownError) &&
      (YEAR_REFUSAL_CODES.include?(response.code) || empty_dictionary?)
  end

  def empty_dictionary?
    http_ok? && body.present? && valid_json? && Hash.try_convert(json_body)&.key?('dictionnaire')
  end

  def track_outage
    MonitoringService.instance.track_with_added_context(
      'warning',
      'DGFIP dictionaries unavailable, local ones served meanwhile',
      {
        year: context.params[:year],
        errors: context.errors.map(&:code)
      }
    )
  end
end
