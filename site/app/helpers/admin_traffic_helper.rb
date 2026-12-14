module AdminTrafficHelper
  NEW_IP_DELAY = 48.hours
  OFFICE_HOURS = (8...19)

  def traffic_ip_signals(row, allowed_ips:, window:)
    [
      ('hors liste autorisée' if outside_allowlist?(row['ip'], allowed_ips)),
      ('apparue dans les dernières 48 h de la période' if new_in_window?(row, window))
    ].compact
  end

  def traffic_off_hours?(hour)
    OFFICE_HOURS.exclude?(hour.to_i)
  end

  private

  def new_in_window?(row, window)
    row['ip'].present? && window.duration > NEW_IP_DELAY && Time.zone.parse(row['first_seen_at'].to_s) > NEW_IP_DELAY.ago
  end

  def outside_allowlist?(address, allowed_ips)
    return false if allowed_ips.empty? || address.blank?

    allowed_ips.none? { |range| IPAddr.new(range).include?(address) }
  rescue IPAddr::Error
    true
  end
end
