class CspReport
  IGNORED_BLOCKED_ORIGINS = %w[https://cdn.redoc.ly].freeze
  EXTENSION_SCHEMES = %w[chrome-extension moz-extension safari-extension safari-web-extension].freeze
  BLOCKED_KEYWORDS = %w[inline eval wasm-eval trusted-types-policy trusted-types-sink data blob self].freeze
  DISPOSITIONS = %w[enforce report].freeze
  DIRECTIVE_FORMAT = /\A[a-z-]{1,40}\z/
  SERVED_FILE_FORMAT = %r{\A/(assets|vendor)/[\w.-]+(/[\w.-]+)*\z}
  POSITION_FORMAT = /\A\d{1,7}\z/
  UNKNOWN_PATH = '/:unknown'.freeze

  def self.parse(body)
    case JSON.parse(body, symbolize_names: true)
    in { 'csp-report': Hash => report } then new(report)
    else nil
    end
  rescue JSON::ParserError
    nil
  end

  def initialize(raw)
    @raw = raw.filter_map { |key, value| [key.to_s, value.to_s] if scalar?(value) }.to_h
  end

  def valid?
    document_uri.present? && directive.present?
  end

  def ignored?
    IGNORED_BLOCKED_ORIGINS.include?(blocked) || %w[source-file blocked-uri].any? { |key| extension?(@raw[key]) }
  end

  def to_h
    {
      'document-uri' => origin(document_uri) + route_pattern(document_uri),
      'effective-directive' => directive,
      'violated-directive' => directive,
      'blocked-uri' => blocked,
      'source-file' => source_file,
      **position,
      'disposition' => @raw['disposition'].presence_in(DISPOSITIONS)
    }.compact
  end

  private

  def scalar?(value)
    case value
    in String | Integer then true
    else false
    end
  end

  def directive
    [@raw['effective-directive'], @raw['violated-directive'].to_s.split.first].find { |value| DIRECTIVE_FORMAT.match?(value.to_s) }
  end

  def blocked
    value = @raw['blocked-uri'].to_s
    return value if BLOCKED_KEYWORDS.include?(value)

    uri = web_uri(value)
    return origin(uri) if uri

    parse_uri(value)&.scheme&.downcase.presence_in(BLOCKED_KEYWORDS)
  end

  def position
    %w[line-number column-number].index_with { |key| @raw[key].to_i if POSITION_FORMAT.match?(@raw[key].to_s) }
  end

  def source_file
    uri = web_uri(@raw['source-file'])
    return if uri.nil?
    return origin(uri) unless origin(uri) == origin(document_uri)
    return uri.path if SERVED_FILE_FORMAT.match?(uri.path) && uri.path.exclude?('..')

    route_pattern(uri)
  end

  def document_uri
    @document_uri ||= web_uri(@raw['document-uri'])
  end

  def extension?(value)
    scheme = parse_uri(value)&.scheme || value.to_s
    EXTENSION_SCHEMES.include?(scheme.downcase)
  end

  def web_uri(value)
    uri = parse_uri(value)
    uri if %w[http https].include?(uri&.scheme&.downcase) && uri.host.present?
  end

  def origin(uri)
    "#{uri.scheme.downcase}://#{uri.host.downcase}#{":#{uri.port}" unless uri.port == uri.default_port}"
  end

  def route_pattern(uri)
    request = ActionDispatch::Request.new(Rack::MockRequest.env_for("#{origin(uri)}#{uri.path}"))

    Rails.application.reload_routes_unless_loaded
    Rails.application.routes.router.recognize(request) do |route, _params|
      return route.path.spec.to_s.delete_suffix('(.:format)') if route.app.matches?(request)
    end

    UNKNOWN_PATH
  rescue StandardError
    UNKNOWN_PATH
  end

  def parse_uri(value)
    URI.parse(value.to_s.first(2048))
  rescue URI::Error
    nil
  end
end
