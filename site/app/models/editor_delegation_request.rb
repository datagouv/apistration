class EditorDelegationRequest < ApplicationRecord
  CONTACT_FIELDS = %w[family_name given_name email phone_number job_title].freeze
  DATA_PROTECTION_OFFICER_ATTRIBUTES = CONTACT_FIELDS.map { |field| "delegue_protection_donnees_#{field}" }.freeze
  CONTACT_METIER_ATTRIBUTES = CONTACT_FIELDS.map { |field| "contact_metier_#{field}" }.freeze
  CONTACT_ATTRIBUTES = %w[contact_metier contact_technique].product(CONTACT_FIELDS).map { |kind, field| "#{kind}_#{field}" }.freeze
  IMPORTED_DATA_ATTRIBUTES = (DATA_PROTECTION_OFFICER_ATTRIBUTES + CONTACT_ATTRIBUTES).freeze
  DOWNCASED_ATTRIBUTES = %w[delegue_protection_donnees_email contact_metier_email contact_technique_email].freeze

  SIGNATURE_REQUIREMENTS = {
    'contact_technique' => 'contact_technique_email',
    'data_protection_officer' => 'delegue_protection_donnees_email'
  }.freeze

  ANONYMIZED_FIELDS = {
    'email' => :email,
    'given_name' => :first_name,
    'family_name' => :last_name,
    'phone_number' => :phone
  }.freeze

  DATA_PROTECTION_OFFICER_FORM_ATTRIBUTES = %w[
    delegue_protection_donnees_email
    delegue_protection_donnees_phone_number
  ].freeze

  DATA_PROTECTION_OFFICER_DEFAULTS = {
    'delegue_protection_donnees_given_name' => '.',
    'delegue_protection_donnees_family_name' => '.',
    'delegue_protection_donnees_job_title' => 'Délégué à la protection des données',
    'delegue_protection_donnees_phone_number' => '0100000000'
  }.freeze

  MAX_DOCUMENTS = 6
  MAX_DOCUMENT_SIZE = 10.megabytes

  belongs_to :editor_delegation_campaign
  belongs_to :authorization_request
  belongs_to :submitted_by_user,
    class_name: 'User',
    optional: true

  delegate :editor, to: :editor_delegation_campaign

  has_many_attached :cadre_juridique_documents

  store_accessor :data, *IMPORTED_DATA_ATTRIBUTES

  include ContactMetier

  normalizes :contact_email, with: ->(email) { anonymized_in_staging('email', email.strip.downcase.presence) }

  validates :siret, format: { with: /\A\d{14}\z/ }, uniqueness: { scope: :editor_delegation_campaign_id }
  attribute :terms_of_service_accepted, :boolean
  attribute :data_protection_officer_informed, :boolean

  generates_token_for :invitation

  validates :contact_email, presence: true, format: { with: URI::MailTo::EMAIL_REGEXP, allow_blank: true }
  validates :delegue_protection_donnees_email, presence: true, format: { with: URI::MailTo::EMAIL_REGEXP, allow_blank: true }, on: %i[data_protection_officer submission]
  validates :terms_of_service_accepted, :data_protection_officer_informed, acceptance: { accept: true, allow_nil: false }, on: :submission
  validates :submitted_at, :submitted_by_user_id, presence: true, on: :submission

  scope :not_submitted, -> { where(submitted_at: nil) }
  scope :awaiting_data_protection_officer, -> { not_submitted.where(superseded_at: nil).where.not('jsonb_exists_any(data, array[:keys])', keys: DATA_PROTECTION_OFFICER_ATTRIBUTES) }
  scope :not_superseded, -> { where(superseded_at: nil) }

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
    self.data_protection_officer_from_cnil = false
    self.signatory_contact_metier = {}
    assign_attributes(attributes.to_h.slice(*IMPORTED_DATA_ATTRIBUTES))
    data.compact_blank!
  end

  def datapass_data
    editor_delegation_campaign.datapass_data.merge(data)
  end

  def siren
    siret.first(9)
  end

  def prefill_data_protection_officer_from_cnil!(contact)
    with_lock do
      next if submitted? || superseded? || data_protection_officer_given?

      assign_attributes(contact.slice(*DATA_PROTECTION_OFFICER_ATTRIBUTES))
      update!(data_protection_officer_from_cnil: true)
    end
  end

  def data_protection_officer=(attributes)
    assign_attributes(attributes)
    self.data_protection_officer_from_cnil = false if data_changed?
  end

  def data_protection_officer_given?
    data.slice(*DATA_PROTECTION_OFFICER_ATTRIBUTES).compact_blank.any?
  end

  def invitation_path
    Rails.application.routes.url_helpers.editor_delegation_request_path(editor_slug:, token: generate_token_for(:invitation))
  end

  def invitation_url
    "#{ProConnectConfig.host(editor_delegation_campaign.api)}#{invitation_path}"
  end

  def invited_on?(editor_slug:, api:)
    !superseded? && self.editor_slug == editor_slug && editor_delegation_campaign.api == api
  end

  def editor_slug
    editor.name.parameterize
  end

  def data_protection_officer_complete?
    URI::MailTo::EMAIL_REGEXP.match?(delegue_protection_donnees_email.to_s)
  end

  def datapass_contacts
    data.slice(*CONTACT_ATTRIBUTES).compact_blank
  end

  def datapass_data_protection_officer
    DATA_PROTECTION_OFFICER_DEFAULTS.merge(data.slice(*DATA_PROTECTION_OFFICER_ATTRIBUTES).compact_blank)
  end

  def fake_data_protection_officer_phone_number?
    delegue_protection_donnees_phone_number.blank?
  end

  def refused_by_datapass!(reason)
    update!(submitted_at: nil, submitted_by_user: nil, datapass_error: reason)
  end

  def submitted?
    submitted_at.present?
  end

  def superseded?
    superseded_at.present?
  end

  def status
    return 'submitted' if submitted?
    return 'superseded' if superseded?

    'draft'
  end

  def missing_for_signature(campaign_data: editor_delegation_campaign.datapass_data)
    return [] if superseded?

    signature_data = campaign_data.merge(data)
    missing = SIGNATURE_REQUIREMENTS.filter_map { |requirement, key| requirement if signature_data[key].blank? }
    missing << 'cadre_juridique_document' if missing_cadre_juridique_document?
    missing
  end

  def missing_cadre_juridique_document?
    editor_delegation_campaign.cadre_juridique_document_required && cadre_juridique_documents.none?
  end

  def deletable?
    !submitted? && authorization_request.external_id.nil? && authorization_request.status == 'draft'
  end

  def destroy_with_authorization_request!
    active_delegations = authorization_request.editor_delegations.reject(&:revoked_at)
    destroy!
    authorization_request.reload.destroy!
    active_delegations
  end

  def inactive_at_insee?
    Organization.find_by(siret:)&.inactive_at_insee? || false
  end

  def absent_from_last_import?
    editor_delegation_campaign.imported? && imported_at < editor_delegation_campaign.last_imported_at
  end
end
