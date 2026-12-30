class EndpointVersions
  Version = Data.define(:uid, :name, :controllers) do
    def self.from(endpoint)
      new(uid: endpoint.uid, name: endpoint.path[%r{/(v\d+)/}, 1], controllers: [endpoint.controller, *endpoint.modality_controllers].uniq)
    end

    def number
      name.delete_prefix('v').to_i
    end

    def called?(controller, api_version)
      name == api_version && controllers.include?(controller)
    end
  end

  attr_reader :endpoint

  delegate :uid, to: :endpoint

  def self.replacing(api)
    endpoint_class(api).all.map { |endpoint| new(endpoint) }.select { |versions| versions.old.any? }
  end

  def self.find(api, uid)
    new(endpoint_class(api).find(uid))
  end

  def self.endpoint_class(api)
    "API#{api.classify}::Endpoint".constantize
  end

  def initialize(endpoint)
    @endpoint = endpoint
  end

  def current
    @current ||= Version.from(endpoint)
  end

  def old
    @old ||= replaced_uids
      .map { |uid| Version.from(endpoint.class.find(uid)) }
      .select { |version| version.controllers.intersect?(RouteScopesStore.controllers) }
      .sort_by { |version| [-version.number, version.uid] }
  end

  def all
    [current, *old]
  end

  def title
    "#{endpoint.title} (#{current.name})"
  end

  def label(version)
    homonym?(version) ? "#{version.name} (#{version.uid})" : version.name
  end

  def fingerprint
    Digest::SHA256.hexdigest(all.map(&:to_h).to_json).first(8)
  end

  def matching(controller, api_version)
    all.find { |version| version.called?(controller, api_version) }
  end

  private

  def homonym?(version)
    all.many? { |other| other.name == version.name }
  end

  def replaced_uids
    replaced = [uid]
    replaced.each { |known_uid| replaced.concat(directly_replaced_by(known_uid) - replaced) }
    replaced.drop(1)
  end

  def directly_replaced_by(known_uid)
    declared = sheets.find { |sheet| sheet['uid'] == known_uid }.fetch('old_endpoint_uids', nil) || []
    declaring = sheets.select { |sheet| Array(sheet['new_endpoint_uids']).include?(known_uid) }.pluck('uid')

    declared | declaring
  end

  def sheets
    endpoint.class.endpoints_store_class.all
  end
end
