class GeoipDatabaseStorage
  class NotConfiguredError < StandardError; end

  KEY = 'geoip/GeoLite2-Country.mmdb'.freeze

  def download_unless_known
    object = client.get_object(bucket: credentials[:bucket], key: KEY, if_none_match: @known_etag)
    content = object.body.read.b
    yield content
    @known_etag = object.etag
  rescue Aws::S3::Errors::NotModified
    nil
  end

  private

  def client
    @client ||= S3Client.build(credentials)
  end

  def credentials
    @credentials ||= Siade.credentials.fetch(:geoip_storage, nil) || raise(NotConfiguredError, 'geoip_storage is missing from the credentials')
  end
end
