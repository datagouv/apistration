class EditorDelegationRequest < ApplicationRecord
  CONTACT_FIELDS = %w[family_name given_name email phone_number job_title].freeze
  DATA_PROTECTION_OFFICER_ATTRIBUTES = CONTACT_FIELDS.map { |field| "delegue_protection_donnees_#{field}" }.freeze
  CONTACT_ATTRIBUTES = %w[contact_metier contact_technique].product(CONTACT_FIELDS).map { |kind, field| "#{kind}_#{field}" }.freeze
  IMPORTED_DATA_ATTRIBUTES = (DATA_PROTECTION_OFFICER_ATTRIBUTES + CONTACT_ATTRIBUTES).freeze
  DOWNCASED_ATTRIBUTES = %w[delegue_protection_donnees_email contact_metier_email contact_technique_email].freeze

  DATA_PROTECTION_OFFICER_DEFAULTS = {
    'delegue_protection_donnees_given_name' => '.',
    'delegue_protection_donnees_family_name' => '.',
    'delegue_protection_donnees_job_title' => 'Délégué à la protection des données',
    'delegue_protection_donnees_phone_number' => '0100000000'
  }.freeze

  SIGNATURE_REQUIREMENTS = {
    'contact_metier' => 'contact_metier_email',
    'contact_technique' => 'contact_technique_email',
    'data_protection_officer' => 'delegue_protection_donnees_email'
  }.freeze

  ANONYMIZED_FIELDS = {
    'email' => :email,
    'given_name' => :first_name,
    'family_name' => :last_name,
    'phone_number' => :phone
  }.freeze

  MAX_DOCUMENTS = 6
  MAX_DOCUMENT_SIZE = 10.megabytes

  belongs_to :editor_delegation_campaign
  belongs_to :authorization_request

  delegate :editor, to: :editor_delegation_campaign

  has_many_attached :cadre_juridique_documents

  store_accessor :data, *IMPORTED_DATA_ATTRIBUTES

  normalizes :contact_email, with: ->(email) { anonymized_in_staging('email', email.strip.downcase.presence) }

  validates :siret, format: { with: /\A\d{14}\z/ }, uniqueness: { scope: :editor_delegation_campaign_id }
  validates :contact_email, presence: true, format: { with: URI::MailTo::EMAIL_REGEXP, allow_blank: true }

  scope :not_submitted, -> { where(submitted_at: nil) }

  IMPORTED_DATA_ATTRIBUTES.each do |attribute|
    define_method(:"#{attribute}=") do |value|
      value = value&.strip
      value = value&.downcase if DOWNCASED_ATTRIBUTES.include?(attribute)

      super(self.class.anonymized_in_staging(attribute, value.presence))
    end
  end

  def self.anonymized_in_staging(attribute, value)
    kind = ANONYMIZED_FIELDS.find { |field, _| attribute.end_with?(field) }&.last
    Rails.env.staging? && kind ? PersonalDataAnonymizer.public_send(kind, value) : value
  end

  def imported_data=(attributes)
    self.data = {}
    assign_attributes(attributes.to_h.slice(*IMPORTED_DATA_ATTRIBUTES))
    data.compact_blank!
  end

  def datapass_data
    editor_delegation_campaign.datapass_data.merge(data)
  end

  def datapass_data_protection_officer
    DATA_PROTECTION_OFFICER_DEFAULTS.merge(data.slice(*DATA_PROTECTION_OFFICER_ATTRIBUTES).compact_blank)
  end

  def submitted?
    submitted_at.present?
  end

  def missing_for_signature(campaign_data: editor_delegation_campaign.datapass_data)
    signature_data = campaign_data.merge(data)
    missing = SIGNATURE_REQUIREMENTS.filter_map { |requirement, key| requirement if signature_data[key].blank? }
    missing << 'cadre_juridique_document' if missing_cadre_juridique_document?
    missing
  end

  def missing_cadre_juridique_document?
    editor_delegation_campaign.cadre_juridique_document_required && cadre_juridique_documents.none?
  end

  def absent_from_last_import?
    editor_delegation_campaign.imported? && imported_at < editor_delegation_campaign.last_imported_at
  end
end
