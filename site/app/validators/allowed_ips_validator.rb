class AllowedIpsValidator < ActiveModel::EachValidator
  MAX_ENTRIES = 10
  MIN_IPV4_PREFIX = 24
  MIN_IPV6_PREFIX = 48

  def self.parse(entry)
    entry.is_a?(IPAddr) ? entry : IPAddr.new(entry.to_s)
  rescue IPAddr::Error
    nil
  end

  def self.unmapped(entry)
    ip = parse(entry)
    return entry unless ip&.ipv4_mapped?

    native = ip.native
    native.prefix == 32 ? native.to_s : native.cidr
  end

  def validate_each(record, attribute, value)
    return if value.blank?

    record.errors.add(attribute, :too_many_ips, count: MAX_ENTRIES) if value.size > MAX_ENTRIES

    entries(record, attribute, value).each { |entry| validate_entry(record, attribute, entry) }
  end

  private

  def entries(record, attribute, value)
    return value unless record.respond_to?(:read_attribute_before_type_cast)

    raw = record.read_attribute_before_type_cast(attribute)
    raw.is_a?(Array) ? raw : value
  end

  def validate_entry(record, attribute, entry)
    ip = self.class.parse(entry)&.native

    return record.errors.add(attribute, :invalid_ip, entry:) if ip.nil?
    return record.errors.add(attribute, :ip_range_too_wide, entry:) if too_wide?(ip)

    record.errors.add(attribute, :forbidden_ip, entry:) if forbidden?(ip)
  end

  def too_wide?(addr)
    addr.prefix < (addr.ipv4? ? MIN_IPV4_PREFIX : MIN_IPV6_PREFIX)
  end

  def forbidden?(addr)
    addr.private? || addr.loopback? || addr.link_local?
  end
end
