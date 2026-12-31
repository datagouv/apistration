class SecurityReview::WideRange < SecurityReview::Problem
  MAX_SIZE = 2**(32 - AllowedIpsValidator::MIN_IPV4_PREFIX)
  IPV4_IN_IPV6 = IPAddr.new('::ffff:0.0.0.0/96')

  Range = Data.define(:cidr, :size, :editor)

  def raised?
    ranges.any?
  end

  def facts
    ranges.map(&:cidr).uniq.sort
  end

  def editor
    ranges.first.editor
  end

  def ranges
    @ranges ||= subject.callers.flat_map(&:applied_ips).uniq.filter_map { |allowed_ip| range_of(allowed_ip) }.select { |range| range.size > MAX_SIZE }.uniq { |range| [range.cidr, range.editor] }
  end

  private

  def range_of(allowed_ip)
    address = AllowedIpsValidator.parse(AllowedIpsValidator.unmapped(allowed_ip.entry))

    Range.new(cidr: address.cidr, size: size_of(address), editor: allowed_ip.editor) if address
  end

  def size_of(address)
    return 2**(32 - address.prefix) if address.ipv4?

    address.include?(IPV4_IN_IPV6) ? 2**32 : 0
  end
end
