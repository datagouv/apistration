require 'maxmind/db'

class GeoipDatabase
  REFRESH_INTERVAL = 1.hour
  RETRY_INTERVAL = 5.minutes
  MAX_AGE = 30.days
  COUNTRY_CODE_FORMAT = /\A[A-Z]{2}\z/
  LOCAL_COPY = Rails.root.join('tmp/geoip/GeoLite2-Country.mmdb')

  class << self
    attr_writer :current

    def current
      @current ||= new
    end
  end

  def initialize(local_copy: LOCAL_COPY, storage: GeoipDatabaseStorage.new)
    @local_copy = local_copy
    @storage = storage
    @refresh_scheduling = Mutex.new
    @next_refresh_at = Time.zone.at(0)
    @ongoing_alerts = Set.new
  end

  def country_code(ip_address)
    refresh_in_background if refresh_due?

    @reader&.get(ip_address)&.dig('country', 'iso_code')&.slice(COUNTRY_CODE_FORMAT)
  rescue IPAddr::Error
    nil
  rescue StandardError => e
    alert('lookup', "IP geolocation database not usable (#{e.class.name})")
    nil
  end

  def refresh
    load_local_copy if @reader.nil?
    @storage.download_unless_known { |content| replace_with(content) }
    alert_if_outdated
    @ongoing_alerts.delete('not_refreshed')
  rescue StandardError => e
    @next_refresh_at = RETRY_INTERVAL.from_now
    alert('not_refreshed', "IP geolocation database not refreshed (#{e.class.name})")
  end

  private

  def refresh_due?
    @next_refresh_at.past?
  end

  def refresh_in_background
    @refresh_scheduling.synchronize do
      return unless refresh_due?

      @next_refresh_at = REFRESH_INTERVAL.from_now
    end

    Thread.new { refresh }
  end

  def load_local_copy
    @reader = open_database(File.binread(@local_copy)) if File.exist?(@local_copy)
  rescue StandardError => e
    alert('local_copy', "Local copy of the IP geolocation database not read (#{e.class.name})")
  end

  def replace_with(content)
    @reader = open_database(content)
    @ongoing_alerts.delete('lookup')
    write_local_copy(content)
  end

  def open_database(content)
    MaxMind::DB.new(content, mode: MaxMind::DB::MODE_PARAM_IS_BUFFER)
  end

  def write_local_copy(content)
    FileUtils.mkdir_p(File.dirname(@local_copy))
    File.atomic_write(@local_copy) { |file| file.binmode.write(content) }
    @ongoing_alerts.delete('local_copy')
  rescue SystemCallError => e
    alert('local_copy', "Local copy of the IP geolocation database not written (#{e.class.name})")
  end

  def alert_if_outdated
    return @ongoing_alerts.delete('outdated') if Time.zone.at(@reader.metadata.build_epoch) > MAX_AGE.ago

    alert('outdated', 'IP geolocation database older than 30 days')
  end

  def alert(problem, message)
    return unless @ongoing_alerts.add?(problem)

    MonitoringService.instance.track('warning', message, fingerprint: ['geoip_database', problem])
  end
end
