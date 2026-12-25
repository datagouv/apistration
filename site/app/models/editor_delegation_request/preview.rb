class EditorDelegationRequest::Preview
  CONTACT_SECTIONS = {
    'data_protection_officer' => 'delegue_protection_donnees',
    'contact_metier' => 'contact_metier',
    'contact_technique' => 'contact_technique'
  }.freeze
  REQUEST_KEYS = %w[intitule description scopes].freeze
  LEGAL_KEYS = [EditorDelegationCampaign::CADRE_JURIDIQUE_URL_KEY, 'cadre_juridique_nature', DatapassReferential::RECIPIENTS_KEY, DatapassReferential::RETENTION_KEY].freeze
  SIGNATURE_REQUIREMENT_BY_KEY = EditorDelegationRequest::SIGNATURE_REQUIREMENTS.invert.freeze

  Section = Data.define(:key, :fields)
  Field = Data.define(:key, :value, :source, :missing, :asked) do
    def self.given?(value)
      value == false || value.present?
    end

    def given?
      self.class.given?(value)
    end
  end

  attr_reader :request

  def initialize(request)
    @request = request
  end

  def sections
    @sections ||= [
      section('request', REQUEST_KEYS),
      section('legal', LEGAL_KEYS),
      *CONTACT_SECTIONS.map { |key, prefix| section(key, EditorDelegationRequest::CONTACT_FIELDS.map { |field| "#{prefix}_#{field}" }) },
      section('other', datapass_data.keys - known_keys)
    ].select { |section| section.fields.any? }
  end

  def missing
    @missing ||= inactive_at_insee? ? [] : request.missing_for_signature(campaign_data:)
  end

  def ready_for_signature?
    request.status == 'draft' && missing.empty? && !inactive_at_insee?
  end

  def inactive_at_insee?
    @inactive_at_insee = request.inactive_at_insee? if @inactive_at_insee.nil?
    @inactive_at_insee
  end

  def contact_metier_asked?
    request.status == 'draft' && !inactive_at_insee? && request.contact_metier_missing?(campaign_data:)
  end

  def scope_label(value)
    scopes_by_value[value]&.label || value
  end

  private

  def section(key, field_keys)
    Section.new(key:, fields: field_keys.map { |field_key| field(field_key) })
  end

  def field(key)
    Field.new(key:, value: datapass_data[key], source: source(key), missing: missing.include?(SIGNATURE_REQUIREMENT_BY_KEY[key]), asked: asked?(key))
  end

  def asked?(key)
    EditorDelegationRequest::CONTACT_METIER_ATTRIBUTES.include?(key) && !Field.given?(datapass_data[key]) && contact_metier_asked?
  end

  def source(key)
    return unless Field.given?(datapass_data[key])
    return 'signatory' if signatory_contact_metier.key?(key)
    return 'editor_default' if data_protection_officer_default?(key)
    return imported_source(key) if request.data.key?(key)
    return technical_contact_source(key) if technical_contact_data.key?(key)
    return 'campaign' if key == EditorDelegationCampaign::CADRE_JURIDIQUE_URL_KEY

    'datapass_form'
  end

  def technical_contact_source(key)
    placeholders = [EditorDelegationCampaign::TechnicalContact::DEFAULTS[key], EditorDelegationCampaign::TechnicalContact::NAME_PLACEHOLDER]
    placeholders.include?(technical_contact_data[key]) ? 'editor_default' : 'editor'
  end

  def imported_source(key)
    request.data_protection_officer_from_cnil && EditorDelegationRequest::DATA_PROTECTION_OFFICER_ATTRIBUTES.include?(key) ? 'cnil' : 'import'
  end

  def known_keys
    REQUEST_KEYS + LEGAL_KEYS + EditorDelegationRequest::IMPORTED_DATA_ATTRIBUTES
  end

  def datapass_data
    @datapass_data ||= campaign_data.merge(request.data, signatory_contact_metier, request.datapass_data_protection_officer)
  end

  def data_protection_officer_default?(key)
    EditorDelegationRequest::DATA_PROTECTION_OFFICER_DEFAULTS.key?(key) && request.data[key].blank?
  end

  def signatory_contact_metier
    @signatory_contact_metier ||= request.contact_metier(campaign_data:).except(*request.editor_contact_metier(campaign_data:).keys)
  end

  def campaign_data
    @campaign_data ||= campaign.datapass_data
  end

  def technical_contact_data
    @technical_contact_data ||= campaign.editor_technical_contact.datapass_data
  end

  def scopes_by_value
    @scopes_by_value ||= Array(DatapassReferential.new(campaign.api).scopes).index_by(&:value)
  end

  def campaign
    request.editor_delegation_campaign
  end
end
