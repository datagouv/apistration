class DocumentStorage::Swift
  HOSTING_ERRORS = [
    Excon::Error::InternalServerError,
    Excon::Error::Socket,
    Excon::Error::ServiceUnavailable,
    Excon::Error::Timeout
  ].freeze

  def self.connexion
    @connexion ||= Fog::OpenStack::Storage.new(Fog.credentials)
  end

  def upload(path, content, expires_in:)
    connexion.put_object(container_name, path, content, { 'X-Delete-After' => expires_in })
    public_url(path)
  end

  def hosting_errors
    HOSTING_ERRORS
  end

  private

  def public_url(path)
    document_url(path).sub(
      %r{https.*/AUTH_[[:alnum:]]*/},
      Siade.credentials[:public_storage_url]
    )
  end

  def document_url(path)
    connexion.public_url(container_name, path)
  end

  def container_name
    Rails.env.production? ? 'siade' : 'siade_dev'
  end

  def connexion
    self.class.connexion
  end
end
