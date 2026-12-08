class DocumentStorage::S3
  module ServerError
    def self.===(error)
      error.class <= Aws::S3::Errors::ServiceError && error.context.http_response.status_code >= 500
    end
  end

  HOSTING_ERRORS = [
    ServerError,
    Aws::S3::Errors::RequestTimeout,
    Seahorse::Client::NetworkingError
  ].freeze

  def initialize(credentials)
    @credentials = credentials
  end

  def upload(path, content, expires_in:)
    client.put_object(bucket:, key: path, body: content, content_type: Marcel::MimeType.for(name: path))
    Aws::S3::Presigner.new(client:).presigned_url(:get_object, bucket:, key: path, expires_in:)
  end

  def hosting_errors
    HOSTING_ERRORS
  end

  private

  attr_reader :credentials

  def bucket
    credentials[:bucket]
  end

  def client
    @client ||= Aws::S3::Client.new(
      endpoint: credentials[:endpoint],
      region: credentials[:region],
      access_key_id: credentials[:access_key_id],
      secret_access_key: credentials[:secret_access_key],
      force_path_style: true
    )
  end
end
