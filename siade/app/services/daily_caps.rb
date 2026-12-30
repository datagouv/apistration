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

  def operation_ids
    @endpoint_limits.keys
  end

  private

  def index_endpoint_limits(tiers)
    tiers.each_value.with_object({}) do |tier, limits|
      tier[:endpoints].each { |operation_id| limits[operation_id] = tier[:limit] }
    end
  end

  def api_of(operation_id)
    operation_id.start_with?('api_particulier_') ? :api_particulier : :api_entreprise
  end
end
