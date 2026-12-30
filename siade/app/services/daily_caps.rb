class DailyCaps
  def self.instance
    @instance ||= new
  end

  def initialize(config = Rails.configuration.daily_caps)
    @endpoint_limits = index_endpoint_limits(config[:tiers])
    @total_limits = config[:totals]
  end

  def endpoint_limit(operation_id)
    @endpoint_limits[operation_id]
  end

  def total_scope(operation_id)
    "#{api_of(operation_id)}_total"
  end

  def total_limit(operation_id)
    @total_limits.fetch(api_of(operation_id))
  end

  def limits(operation_id, exceptions = {})
    total_scope = total_scope(operation_id)
    total = total_limit(operation_id)

    {
      operation_id => [endpoint_limit(operation_id), exceptions[operation_id]].compact.max,
      total_scope => [total + raised_by(exceptions, api_of(operation_id)), exceptions[total_scope]].compact.max
    }
  end

  def operation_ids
    @endpoint_limits.keys
  end

  private

  def index_endpoint_limits(tiers)
    tiers.each_value.with_object({}) do |tier, limits|
      tier[:endpoints].each { |operation_id| limits[operation_id] = tier[:limit] }
    end
  end

  def raised_by(exceptions, api)
    exceptions.sum do |scope, daily_limit|
      default = endpoint_limit(scope)
      default && api_of(scope) == api ? [daily_limit - default, 0].max : 0
    end
  end

  def api_of(operation_id)
    operation_id.start_with?('api_particulier_') ? :api_particulier : :api_entreprise
  end
end
