# rubocop:disable-next Metrics/ClassLength
class AbstractEndpoint
  include AbstractAPIClass
  include ActiveModel::Model

  attr_accessor :uid,
    :path,
    :controller,
    :beta,
    :alert,
    :novelty,
    :ping_url,
    :new_version,
    :provider_uids,
    :parameters,
    :perimeter,
    :parameters_details,
    :data,
    :historique,
    :keywords,
    :api_cgu,
    :datagouv_uid,
    :socle_de_base,
    :sync_with_datagouv

  attr_writer :new_endpoint_uids, :old_endpoint_uids, :production_date, :first_version_production_date

  def self.all
    endpoints_store_class.all.map do |endpoint|
      new(endpoint)
    end
  end

  def self.find(uid)
    available_endpoint = endpoints_store_class.find(uid)

    raise not_found(uid) if available_endpoint.blank?

    new(available_endpoint)
  end

  def self.at_path(path)
    available_endpoint = endpoints_store_class.all.find { |endpoint| endpoint['path'] == path }

    new(available_endpoint) if available_endpoint
  end

  def self.not_found(uid)
    ActiveRecord::RecordNotFound.new("uid '#{uid}' does not exist in #{endpoints_store_class}", self, :uid, uid)
  end

  def self.endpoints_store_class
    Kernel.const_get("#{api.classify}::EndpointsStore")
  end

  def id
    @id ||= uid.gsub('/', '_')
  end

  def title
    @title ||= if open_api_definition.present? && open_api_definition['summary'].present?
                 open_api_definition['summary'].gsub(/\[.*?\]/, '').strip
               else
                 'Titre indisponible'
               end
  end

  def description
    @description ||= open_api_definition['description']
  end

  def deprecated
    @deprecated ||= (open_api_definition['deprecated'].nil? ? false : open_api_definition['deprecated'])
  end

  def deprecated?
    deprecated
  end

  def incoming
    @incoming ||= open_api_definition['tags'].nil? ? false : open_api_definition['tags'].include?('Prochainement')
  end

  def incoming?
    incoming
  end

  def beta?
    beta.present? && beta
  end

  def novelty?
    novelty.present? && novelty
  end

  def from_v2?
    false
  end

  def new_version?
    new_version.present? && new_version
  end

  def sync_with_datagouv?
    sync_with_datagouv.nil? || sync_with_datagouv
  end

  def api_status
    return if ping_url.blank?

    @api_status ||= ProviderPings.new(api).check(ping_url)&.status || :pending
  end

  def pending_status
    return 'novelty' if novelty?
    return 'beta' if beta?
    return 'new_version' if new_version?
    return 'deprecated' if deprecated?

    'incoming' if incoming?
  end

  def new_endpoints
    return [] if !deprecated? || @new_endpoint_uids.blank?

    @new_endpoint_uids.map do |new_endpoint_uid|
      self.class.find(new_endpoint_uid)
    end
  end

  def old_endpoints
    @old_endpoints ||= (@old_endpoint_uids || []).map do |old_endpoint_uid|
      self.class.find(old_endpoint_uid)
    end
  end

  def production_date
    @production_date.presence
  end

  def first_version_production_date
    @first_version_production_date.presence
  end

  def historicized?
    historique.present? || old_endpoints.any? || production_date.present?
  end

  def implemented?
    true
  end

  def attributes
    @attributes ||= extract_data_from_schema
  end

  def scopes
    @scopes ||= RouteScopesStore.scopes_for(controller)
  end

  def modality_controllers
    modalities_by_controller.keys
  end

  def modalities_by_controller
    @modalities_by_controller ||= RouteScopesStore.controllers
      .select { |known| known.start_with?(modality_controllers_prefix) }
      .index_with { |known| known.delete_prefix(modality_controllers_prefix) }
  end

  def redoc_anchor
    @redoc_anchor ||= "tag/#{tag_for_redoc}/paths/#{path_for_redoc}/get"
  end

  def example_payload
    @example_payload ||= response_schema['example'] ||
                         OpenAPISchemaToExample.new(response_schema).perform
  end

  def response_schema
    ok_response = open_api_definition['responses']['200']

    return if ok_response.blank?

    ok_response['content']['application/json']['schema']
  end

  def provider_errors
    @provider_errors ||= errors_nomenclature.errors_for(operation_id)
  end

  def errors_nomenclature_url
    "#{Kernel.const_get(api.classify)::ERRORS_NOMENCLATURE_URL}?operation_id=#{operation_id}"
  end

  def france_connect_provider_errors
    @france_connect_provider_errors ||= errors_only_in(sibling_operation_id('france_connect'))
  end

  def ine_provider_errors
    @ine_provider_errors ||= errors_only_in(sibling_operation_id('ine'))
  end

  def nir_provider_errors
    @nir_provider_errors ||= errors_only_in(sibling_operation_id('nir'))
  end

  def collection?
    response_schema['properties']['data']['type'] == 'array'
  end

  def faq
    @faq || []
  end

  def faq=(faq)
    @faq = faq.map do |faq_entry|
      {
        'question' => faq_entry['q'],
        'answer' => MarkdownInterpolator.new(faq_entry['a']).perform
      }
    end
  end

  def open_api_definition
    @open_api_definition ||= Kernel.const_get(self.class.name.split('::')[0])::OpenAPIDefinition.get(path)
  end

  def throttle
    return unless operation_id

    @throttle ||= ThrottleStore.for_operation_id(operation_id.sub(/_v\d+_/, '_v3_'))
  end

  def providers
    Kernel.const_get(api.classify)::Provider.filter_by_uid(provider_uids)
  end

  def cas_usages
    Kernel.const_get("#{api.classify}::CasUsage").for_endpoint(uid, api:)
  end

  def fiches_pratiques
    return [] unless api == 'api_entreprise' && socle_de_base?

    [APIEntreprise::FichePratique.find('socle_de_base')]
  end

  def socle_de_base?
    socle_de_base.present?
  end

  def socle_de_base_comment
    Hash.try_convert(socle_de_base)&.fetch('comment', nil)
  end

  def test_cases_external_url
    "https://github.com/datagouv/apistration/tree/develop/mocks/payloads/#{operation_id}"
  end

  def operation_id
    open_api_definition.dig('responses', '200', 'x-operationId')
  end

  private

  def errors_nomenclature
    Kernel.const_get(api.classify)::ErrorsNomenclature
  end

  def modality_controllers_prefix
    "#{controller.to_s.sub(/_with_\w+\z/, '')}_with_"
  end

  def sibling_operation_id(modality)
    return if operation_id.blank?

    sibling = operation_id.sub(/_with_\w+\z/, "_with_#{modality}")

    sibling unless sibling == operation_id
  end

  def errors_only_in(other_operation_id)
    return {} if other_operation_id.blank?

    errors_nomenclature.errors_for(other_operation_id).filter_map { |status, errors|
      extra = errors - provider_errors.fetch(status, [])

      [status, extra] if extra.any?
    }.to_h
  end

  def tag_for_redoc
    return unless open_api_definition['tags']

    open_api_definition['tags'].first.gsub('&', 'and').parameterize(separator: '-', preserve_case: true)
  end

  def path_for_redoc
    path.gsub('/', '~1')
  end

  def extract_data_from_schema
    properties_path = %w[properties data properties]
    properties_path.insert(2, 'items') if collection?
    properties_path.insert(-1, 'data') if collection?
    properties_path.insert(-1, 'properties') if collection?

    response_schema.dig(*properties_path) || {}
  end

  def extract_properties_from_schema(name)
    properties_path = ['properties', 'data', 'properties', name]
    properties_path.insert(2, 'items') if collection?

    response_schema.dig(*properties_path).try(:[], 'properties') || {}
  end

  def extract_root_properties_from_schema(name)
    response_schema.dig('properties', name).try(:[], 'properties') || {}
  end
end
