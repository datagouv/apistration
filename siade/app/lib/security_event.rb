module SecurityEvent
  NOTIFICATION_NAME = 'security_event'.freeze
  CATALOG_PATH = Rails.root.join('config/security_events.yml')
  SERVICE = 'siade'.freeze
  REQUEST_CONTEXT_KEY = :security_event_request
  CAPABILITY_PATH = %r{\A(/api/attestations|/proxy/files|/proxy/(?:inpi|siaf/fondations|siaf/associations)/download)/[^/]+}
  FILTERED = '[FILTERED]'.freeze

  class UndeclaredError < StandardError; end

  class << self
    def emit(name, target:, actor:, details: {})
      details = details.compact
      details = details.merge(catalog_error: report_catalog_error(name.to_s, details, target)).compact

      Rails.event.notify(NOTIFICATION_NAME, { event: name.to_s, actor:, target:, details: details.presence }.compact)
    end

    def api_client_actor
      { email: nil, role: 'api_client' }
    end

    def filtered_path(path)
      path.squeeze('/').sub(CAPABILITY_PATH, "\\1/#{FILTERED}")
    end

    def catalog
      @catalog ||= YAML.load_file(CATALOG_PATH)
    end

    private

    def report_catalog_error(name, details, target)
      error = catalog_error(name, details, target)
      return if error.nil?

      Rails.error.unexpected(UndeclaredError.new(error))
      error
    end

    def catalog_error(name, details, target)
      declaration = catalog['events'][name]
      return "#{name} is not declared in the security events catalog" if declaration.nil?
      return "#{name} is not declared for #{SERVICE}" if declaration['services'].exclude?(SERVICE)

      undeclared_details = details.keys.map(&:to_s) - declaration.fetch('details', []) - catalog['common_details']
      return "#{name} details are not declared: #{undeclared_details.join(', ')}" if undeclared_details.any?

      target_error(name, target)
    end

    def target_error(name, target)
      fields = catalog['target_types'][target[:type].to_s]
      return "#{name} target type #{target[:type]} is not declared" if fields.nil?

      undeclared_fields = target.keys.map(&:to_s) - ['type'] - fields
      "#{name} target fields are not declared: #{undeclared_fields.join(', ')}" if undeclared_fields.any?
    end
  end
end
