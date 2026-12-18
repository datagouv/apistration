class AllowedIpsValidator < ActiveModel::EachValidator
  MAX_ENTRIES = 10
  MIN_IPV4_PREFIX = 24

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

    ipv6_entries, ipv4_entries = addresses_by_family(record, attribute, value)

    refuse_ipv6(record, attribute, ipv6_entries.map(&:first))
    ipv4_entries.each { |entry, address| validate_entry(record, attribute, entry, address) }
  end

  private

  def entries(record, attribute, value)
    return value unless record.respond_to?(:read_attribute_before_type_cast)

    raw = record.read_attribute_before_type_cast(attribute)
    raw.is_a?(Array) ? raw : value
  end

  def addresses_by_family(record, attribute, value)
    entries(record, attribute, value)
      .map { |entry| [entry, address_of(entry)] }
      .partition { |_entry, address| address&.ipv6? }
  end

  def address_of(entry)
    ip = self.class.parse(entry)
    ip&.ipv4_mapped? ? ip.native : ip
  end

  def refuse_ipv6(record, attribute, ipv6_entries)
    return if ipv6_entries.empty?

    record.errors.add(attribute, :ipv6_not_supported, count: ipv6_entries.size, entries: ipv6_entries.join(', '))
  end

  def validate_entry(record, attribute, entry, address)
    return record.errors.add(attribute, :invalid_ip, entry:) if address.nil?
    return record.errors.add(attribute, :ip_range_too_wide, entry:) if too_wide?(address)

    record.errors.add(attribute, :forbidden_ip, entry:) if forbidden?(address)
  end

  def too_wide?(addr)
    addr.prefix < MIN_IPV4_PREFIX
  end

  def forbidden?(addr)
    addr.private? || addr.loopback? || addr.link_local?
  end
end
