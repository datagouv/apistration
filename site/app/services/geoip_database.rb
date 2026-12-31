require 'maxmind/db'

class GeoipDatabase
  REFRESH_INTERVAL = 1.day
  RETRY_INTERVAL = 5.minutes
  LOADING = Mutex.new

  class << self
    def load
      new(ActiveStorage::Blob.service.download(self::STORAGE_KEY))
    rescue ActiveStorage::FileNotFoundError
      nil
    end

    def current
      LOADING.synchronize do
        refresh if @refresh_at.nil? || @refresh_at.past?
        @current
      end
    end

    def forget
      LOADING.synchronize { @current = @refresh_at = nil }
    end

    private

    def refresh
      @current = load_or_report
      @refresh_at = (@current ? REFRESH_INTERVAL : RETRY_INTERVAL).from_now
    end

    def load_or_report
      load
    rescue StandardError => e
      MonitoringService.instance.track("#{name} not loaded (#{e.class.name})", level: :error)
      nil
    end
  end

  def initialize(content)
    @database = MaxMind::DB.new(content, mode: MaxMind::DB::MODE_PARAM_IS_BUFFER)
  end

  private

  def record_of(ip_address)
    @database.get(ip_address.to_s) || {}
  rescue IPAddr::Error
    {}
  end
end
