module EndpointHelper
  def endpoint_status_badge(endpoint)
    return if endpoint.pending_status.nil?

    tag.p(endpoint_status_label(endpoint), class: "fr-badge fr-badge--#{endpoint_status_color(endpoint)} fr-mb-2v")
  end

  def order_by_position_or_status(endpoint1, endpoint2)
    return -1 if endpoint1.pending_status && !endpoint2.pending_status
    return 1 if !endpoint1.pending_status && endpoint2.pending_status

    0
  end

  def endpoint_attribute_keys(endpoint)
    return [] unless endpoint.implemented?

    extract_attribute_keys(endpoint.attributes)
  end

  def production_date_label(iso_date)
    format = iso_date.match?(/\A\d{4}-\d{2}\z/) ? '%B %Y' : :long
    l(Date.iso8601(iso_date), format:)
  end

  TABLE_OF_CONTENTS_LABELS = {
    'perimetre' => "Périmètre de l'API",
    'parameters_details' => "Modalités d'appel",
    'donnees' => 'Données distribuées',
    'scopes' => 'Scopes',
    'erreurs' => 'Erreurs',
    'faq' => 'Q & R',
    'historique' => 'Historique de version',
    'cgu' => "Conditions d'utilisation"
  }.freeze

  def endpoint_table_of_contents(endpoint, with_parameters_details: false, with_scopes: false)
    anchors = ['perimetre']
    anchors << 'parameters_details' if with_parameters_details
    anchors += implemented_endpoint_sections(endpoint, with_scopes:) if endpoint.implemented?
    TABLE_OF_CONTENTS_LABELS.slice(*anchors)
  end

  def endpoint_card_title_tag
    controller_name == 'endpoints' ? :h2 : :h3
  end

  private

  def implemented_endpoint_sections(endpoint, with_scopes:)
    {
      'donnees' => true,
      'scopes' => with_scopes && endpoint.scopes.any?,
      'erreurs' => endpoint.provider_errors.any?,
      'faq' => endpoint.faq.any?,
      'historique' => endpoint.historicized?,
      'cgu' => true
    }.select { |_, shown| shown }.keys
  end

  def extract_attribute_keys(attributes, path_keys = [], path_titles = [])
    return [] unless attributes.is_a?(Hash)

    attributes.flat_map do |key, properties|
      build_attribute_entry(key, properties, path_keys, path_titles)
    end
  end

  def build_attribute_entry(key, properties, path_keys, path_titles)
    current_path_keys = path_keys + [key]
    current_path_titles = path_titles + [properties['title'] || key.humanize]

    result = [{ key: current_path_keys.join('->'), display: current_path_titles.join(' → ') }]
    result + extract_nested_keys(properties, current_path_keys, current_path_titles)
  end

  def extract_nested_keys(properties, path_keys, path_titles)
    nested = nested_properties(properties)
    return [] unless nested

    extract_attribute_keys(nested, path_keys, path_titles)
  end

  def nested_properties(properties)
    return properties['properties'] if properties['type'] == 'object'
    return properties.dig('items', 'properties') if properties['type'] == 'array'

    nil
  end

  def endpoint_status_color(endpoint)
    I18n.t("#{endpoint.pending_status}.color")
  end

  def endpoint_status_label(endpoint)
    I18n.t("#{endpoint.pending_status}.label")
  end
end
