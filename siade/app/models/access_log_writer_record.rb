class AccessLogWriterRecord < ActiveRecord::Base
  class UrlNotAllowedError < StandardError; end

  DATABASE_NAME = 'access_logs_writer'.freeze
  WRITER_SETTINGS = %i[username password connect_timeout checkout_timeout variables].freeze
  IGNORED_URL_VARIABLE = 'ACCESS_LOGS_WRITER_DATABASE_URL'.freeze

  self.abstract_class = true

  def self.enabled?
    writer_config.present?
  end

  def self.writer_config
    configurations.configs_for(env_name: Rails.env, name: DATABASE_NAME, include_hidden: true)
  end

  def self.primary_database_with_writer_credentials
    raise UrlNotAllowedError, "#{IGNORED_URL_VARIABLE} would move the writer off the primary database: set ACCESS_LOGS_WRITER_DATABASE_USERNAME and ACCESS_LOGS_WRITER_DATABASE_PASSWORD instead" if ENV.key?(IGNORED_URL_VARIABLE)

    primary_config = configurations.configs_for(env_name: Rails.env, name: 'primary')

    primary_config.configuration_hash.except(:url).merge(writer_config.configuration_hash.slice(*WRITER_SETTINGS))
  end

  private_class_method :writer_config, :primary_database_with_writer_credentials

  connects_to database: { writing: primary_database_with_writer_credentials } if enabled?
end
