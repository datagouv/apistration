class IpWhitelist
  def self.allowed?(allowed_ips, request_ip)
    return true if allowed_ips.blank?

    request_ip_forms = forms_of(IPAddr.new(request_ip))
    allowed_ips.any? do |ip_or_cidr|
      range = IPAddr.new(ip_or_cidr)
      request_ip_forms.any? { |ip| range.include?(ip) }
    rescue IPAddr::Error
      false
    end
  rescue IPAddr::Error
    false
  end

  def self.forms_of(address)
    return [address] unless address.ipv4_mapped?

    [address, address.native]
  end
  private_class_method :forms_of
end
