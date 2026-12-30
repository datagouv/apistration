require 'faraday'
require 'faraday/follow_redirects'
require 'rubygems/package'

class MaxmindClient
  class ChecksumMismatchError < StandardError; end
  class DatabaseMissingFromArchiveError < StandardError; end

  COUNTRY_DATABASE_URL = 'https://download.maxmind.com/geoip/databases/GeoLite2-Country/download'.freeze

  def country_database
    archive = download('tar.gz')
    raise ChecksumMismatchError unless Digest::SHA256.hexdigest(archive) == expected_checksum

    extract_database(archive)
  end

  private

  def expected_checksum
    download('tar.gz.sha256').split.first
  end

  def extract_database(archive)
    Zlib::GzipReader.wrap(StringIO.new(archive)) do |tar|
      Gem::Package::TarReader.new(tar).each do |entry|
        return entry.read if entry.full_name.end_with?('.mmdb')
      end
    end

    raise DatabaseMissingFromArchiveError
  end

  def download(suffix)
    http_connection.get(COUNTRY_DATABASE_URL, { suffix: }).body
  end

  def http_connection
    Faraday.new do |conn|
      conn.request :authorization, :basic, credentials[:account_id], credentials[:license_key]
      conn.response :raise_error, include_request: false
      conn.response :follow_redirects
      conn.options.open_timeout = 5
      conn.options.timeout = 60
    end
  end

  def credentials
    AdminApientreprise.credentials[:geolite2]
  end
end
