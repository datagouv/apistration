class AuthorizationRequestSecuritySettings < ApplicationRecord
  THROTTLE_OVERRIDE_KEYS = %w[limit period].freeze

  belongs_to :authorization_request

  MAX_RATE_LIMIT_PER_MINUTE = 2_147_483_647

  normalizes :allowed_ips, with: ->(entries) { entries.map { |entry| AllowedIpsValidator.unmapped(entry) }.uniq }

  validates :rate_limit_per_minute, numericality: { only_integer: true, greater_than: 0, less_than_or_equal_to: MAX_RATE_LIMIT_PER_MINUTE }, allow_nil: true
  validate :validate_allowed_ips_format
  validate :refuse_ipv6_allowed_ips, if: :allowed_ips_changed?
  validate :validate_throttle_overrides_format, if: :throttle_overrides_changed?

  private

  def validate_throttle_overrides_format
    return if throttle_overrides.blank?

    throttle_overrides.each do |throttle_name, override|
      errors.add(:throttle_overrides, "#{throttle_name.inspect} is not a throttle of throttle.yml") unless ThrottleStore.throttle_names.include?(throttle_name)
      errors.add(:throttle_overrides, "#{throttle_name} must be { \"limit\" => Integer, \"period\" => Integer }, both positive") unless valid_throttle_override?(override)
    end
  end

  def valid_throttle_override?(override)
    override = Hash.try_convert(override)

    override&.keys&.sort == THROTTLE_OVERRIDE_KEYS && override.values.all? { |value| positive_integer?(value) }
  end

  def positive_integer?(value)
    coerced = Integer(value, exception: false)

    coerced.present? && coerced.eql?(value) && coerced.positive?
  end

  def refuse_ipv6_allowed_ips
    ipv6_entries = Array(allowed_ips).select { |entry| AllowedIpsValidator.parse(entry)&.ipv6? }
    return if ipv6_entries.empty?

    errors.add(:allowed_ips, :ipv6_not_supported, count: ipv6_entries.size, entries: ipv6_entries.join(', '))
  end

  def validate_allowed_ips_format
    return if allowed_ips.blank?

    allowed_ips.each do |ip|
      IPAddr.new(ip)
    rescue IPAddr::InvalidAddressError
      errors.add(:allowed_ips, "contains invalid IP or CIDR: #{ip}")
    end
  end
end
