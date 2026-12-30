require 'singleton'

class DailyCapStore
  include Singleton

  Scope = Data.define(:key, :tier, :default_limit) do
    def label
      tier == :total ? 'Total, tous endpoints' : key.sub(/\Aapi_(entreprise|particulier)_/, '')
    end
  end

  def self.reasons
    instance.config['exception_reasons']
  end

  def self.scopes_for(api)
    instance.scopes_for(api)
  end

  def self.scope_for(api, key)
    scopes_for(api).find { |scope| scope.key == key }
  end

  def config
    load_config if Rails.env.development?
    @config
  end

  def scopes_for(api)
    total = Scope.new(key: "api_#{api}_total", tier: :total, default_limit: config['totals'].fetch("api_#{api}"))

    [total, *endpoint_scopes.select { |scope| scope.key.start_with?("api_#{api}_") }]
  end

  private

  def initialize
    load_config
    super
  end

  def load_config
    @config = Rails.application.config_for(:daily_caps).to_h.deep_stringify_keys
  end

  def endpoint_scopes
    config['tiers'].flat_map { |tier, settings|
      settings['endpoints'].map { |key| Scope.new(key:, tier:, default_limit: settings['limit']) }
    }.sort_by(&:key)
  end
end
