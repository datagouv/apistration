class SecurityReview::WideRange < SecurityReview::Problem
  MAX_SIZE = 2**(32 - AllowedIpsValidator::MIN_IPV4_PREFIX)
  IPV4_IN_IPV6 = IPAddr.new('::ffff:0.0.0.0/96')

  def raised?
    wide_ips.any?
  end

  def facts
    subject.callers.flat_map { |caller| wide_ips_of(caller).map { |allowed_ip| [allowed_ip.range.cidr, caller.editor&.id].compact.join(' ') } }.uniq.sort
  end

  def wide_ips
    @wide_ips ||= subject.callers.flat_map { |caller| wide_ips_of(caller) }.uniq { |allowed_ip| [allowed_ip.range.cidr, allowed_ip.editor] }
  end

  def size_of(range)
    return 2**(32 - range.prefix) if range.ipv4?

    range.include?(IPV4_IN_IPV6) ? 2**32 : 0
  end

  private

  def wide_ips_of(caller)
    caller.accepted_ips.select { |allowed_ip| size_of(allowed_ip.range) > MAX_SIZE }
  end
end
