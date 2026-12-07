class Documents::Upload < ApplicationInteractor
  raises HostingServiceError

  before do
    context.errors ||= []
  end

  class << self
    def storage_shared_connexion
      # Fog credentials are set in an initializer
      @storage_shared_connexion ||= Fog::OpenStack::Storage.new(Fog.credentials)
    end

    def s3_client
      @s3_client ||= Aws::S3::Client.new(
        endpoint: s3_credentials[:endpoint],
        region: s3_credentials[:region],
        access_key_id: s3_credentials[:access_key_id],
        secret_access_key: s3_credentials[:secret_access_key],
        force_path_style: true
      )
    end

    # fetch, not []: outside staging [] raises KeyError when the key is missing
    def s3_credentials
      Siade.credentials.fetch(:s3_credentials, nil)
    end
  end

  def call
    context.url = s3? ? upload_to_s3 : upload_to_swift
    context.url_expires_in = file_expired_in
  rescue *uploader_hosting_errors
    context.errors << HostingServiceError.new
    context.fail!
  end

  def upload_to_swift
    store!
    document_public_url
  end

  # The bucket stays private: the link is signed and expires with the document.
  # Old files are removed by the bucket's lifecycle rule (no X-Delete-After in S3).
  def upload_to_s3
    s3_client.put_object(bucket: s3_bucket, key: document_path, body: file_content)
    Aws::S3::Presigner.new(client: s3_client).presigned_url(
      :get_object, bucket: s3_bucket, key: document_path, expires_in: file_expired_in
    )
  end

  def s3?
    self.class.s3_credentials.present?
  end

  def s3_bucket
    self.class.s3_credentials[:bucket]
  end

  def s3_client
    self.class.s3_client
  end

  def store!
    storage.put_object(
      container_name,
      document_path,
      file_content,
      {
        'X-Delete-After' => file_expired_in
      }
    )
  end

  def file_content
    context.content
  end

  def filename
    "#{context.filename}.#{context.file_type}"
  end

  def document_public_url
    document_url.sub(
      %r{https.*/AUTH_[[:alnum:]]*/},
      public_storage_url
    )
  end

  def document_url
    @document_url ||= storage.public_url(container_name, document_path)
  end

  def container_name
    Rails.env.production? ? 'siade' : 'siade_dev'
  end

  def document_path
    @document_path ||= [timestamp_string, secure_token, filename].compact.join('-')
  end

  def timestamp_string
    @timestamp_string ||= Time.now.to_i.to_s
  end

  def secure_token
    @secure_token ||= SecureRandom.hex(20)
  end

  def file_expired_in
    context.expires_in
  end

  def public_storage_url
    Siade.credentials[:public_storage_url]
  end

  def storage
    self.class.storage_shared_connexion
  end

  def uploader_hosting_errors
    [
      Excon::Error::InternalServerError,
      Excon::Error::Socket,
      Excon::Error::ServiceUnavailable,
      Excon::Error::Timeout,
      Aws::S3::Errors::ServiceError,
      Seahorse::Client::NetworkingError
    ]
  end
end
