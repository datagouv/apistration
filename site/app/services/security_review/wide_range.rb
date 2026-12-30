class SecurityReview::WideRange < SecurityReview::Point
  def raised?
    wide_ranges.any?
  end

  def facts
    wide_ranges.map(&:cidr)
  end

  def sizes
    wide_ranges.to_h { |range| [range.cidr, 2**(32 - range.prefix)] }
  end

  private

  def wide_ranges
    @wide_ranges ||= authorization_request.usable_allowed_ip_ranges.select { |range| range.ipv4? && range.prefix < AllowedIpsValidator::MIN_IPV4_PREFIX }
  end
end
