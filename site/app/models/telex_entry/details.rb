class TelexEntry::Details
  Row = Data.define(:key, :value, :previous_value, :change) do
    alias_method :change?, :change
  end

  SHOWN_APART = %w[outcome changed_settings before after].freeze
  PREVIOUS = 'previous_'.freeze

  def initialize(details)
    @details = details
  end

  def rows
    setting_changes + value_changes + plain_values
  end

  private

  def setting_changes
    before, after = @details.values_at('before', 'after').map(&:to_h)

    (before.keys | after.keys).map { |key| change(key, before[key], after[key]) }
  end

  def value_changes
    changed_keys.map { |key| change(key, @details["#{PREVIOUS}#{key}"], @details[key]) }
  end

  def plain_values
    @details
      .except(*SHOWN_APART, *changed_keys, *changed_keys.map { |key| "#{PREVIOUS}#{key}" })
      .map { |key, value| Row.new(key:, value:, previous_value: nil, change: false) }
  end

  def changed_keys
    @details.keys.filter_map { |key| key.delete_prefix(PREVIOUS) if key.start_with?(PREVIOUS) }
  end

  def change(key, previous_value, value)
    Row.new(key:, value:, previous_value:, change: true)
  end
end
