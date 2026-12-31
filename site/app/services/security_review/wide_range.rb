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
    @ranges ||= applied_entries.filter_map do |entry, editor|
      address = AllowedIpsValidator.parse(AllowedIpsValidator.unmapped(entry))

      Range.new(cidr: address.cidr, size: size_of(address), editor:) if address && size_of(address) > MAX_SIZE
    end
  end

  private

  def applied_entries
    own_entries = authorization_request.allowed_ip_ranges.map { |entry| [entry, nil] }

    own_entries.presence || subject.editors_applied.flat_map { |editor| editor.allowed_ips.map { |entry| [entry, editor] } }
  end

  def size_of(address)
    return 2**(32 - address.prefix) if address.ipv4?

    address.include?(IPV4_IN_IPV6) ? 2**32 : 0
  end
end
