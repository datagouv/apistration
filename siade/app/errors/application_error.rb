class ApplicationError
  def self.build_example(**)
    new
  end

  def code
    raise 'It should be override in inherited classes'
  end

  def title
    lookup_error_attribute('title')
  end

  def detail
    lookup_error_attribute('detail')
  end

  def source
    error_entry['source']
  end

  def meta
    {}
  end

  attr_reader :attestation

  def attesting(attestation)
    @attestation = attestation
    self
  end

  def to_h
    {
      code:,
      title:,
      detail:,
      source:,
      meta:
    }
  end

  def monitoring_private_context
    @monitoring_private_context ||= {}
    @monitoring_private_context
  end

  def add_to_monitoring_private_context(context)
    monitoring_private_context.merge!(context)
  end

  attr_accessor :unexposed_provider_error_code

  def tracked?
    @tracked == true
  end

  def mark_as_tracked!
    @tracked = true
  end

  def tracking_level
    'warning'
  end

  def kind
    fail NotImplementedError
  end

  def unidentified_person?
    false
  end

  protected

  def error_entry
    errors_backend.get(code) || {}
  end

  def errors_backend
    ErrorsBackend.instance
  end

  def lookup_error_attribute(attribute)
    error_entry[attribute] ||
      (raise "Attribute '#{attribute}' should be specified in errors config file")
  end
end
