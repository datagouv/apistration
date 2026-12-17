class EditorDelegationCampaign < ApplicationRecord
  CADRE_JURIDIQUE_URL_KEY = 'cadre_juridique_url'.freeze
  SETTINGS = %w[name api datapass_form_uid cadre_juridique_url cadre_juridique_document_required technical_contact_from_editor].freeze

  belongs_to :editor

  has_many :editor_delegation_requests,
    dependent: :restrict_with_exception

  normalizes :name, with: ->(value) { value.squish.presence }
  normalizes :datapass_form_uid, :cadre_juridique_url, with: ->(value) { value.strip.presence }

  validates :name, presence: true, uniqueness: { scope: :editor_id }
  validates :api, inclusion: { in: Editor::APIS }
  validates :datapass_form_uid, presence: true
  validates :cadre_juridique_url, presence: { unless: :cadre_juridique_document_required }, web_address: true
  validate :editor_serves_api
  validate :datapass_form_with_scopes, if: :datapass_form_changed?
  validate :datapass_form_kept_once_imported

  def self.build_for(editor, attributes)
    editor.delegation_campaigns.build.tap { |campaign| campaign.assign_settings(attributes) }
  end

  def assign_settings(attributes)
    assign_attributes(attributes)
    keep_locked_datapass_form
    self.cadre_juridique_url ||= datapass_form&.data&.dig(CADRE_JURIDIQUE_URL_KEY)
  end

  def datapass_form_locked?
    persisted? && editor_delegation_requests.exists?
  end

  def datapass_form
    DatapassReferential.new(api).form(datapass_form_uid) if Editor::APIS.include?(api) && datapass_form_uid
  end

  def datapass_form_name
    datapass_form&.name || datapass_form_uid
  end

  def datapass_data
    datapass_form.prefilled_data.except(CADRE_JURIDIQUE_URL_KEY).merge({ CADRE_JURIDIQUE_URL_KEY => cadre_juridique_url }.compact).merge(editor_technical_contact.datapass_data)
  end

  def editor_technical_contact
    EditorDelegationCampaign::TechnicalContact.new(technical_contact_from_editor ? editor.contacts.by_role.find_by(role: 'technical') : nil)
  end

  def form_uids_of_use_case
    DatapassUseCase.for_form(datapass_form_uid)&.form_uids || [datapass_form_uid]
  end

  def modifiable?
    campaign_requests = editor_delegation_requests.joins(:authorization_request)

    campaign_requests.where.not(submitted_at: nil)
      .or(campaign_requests.where.not(authorization_requests: { external_id: nil }))
      .or(campaign_requests.where.not(authorization_requests: { status: 'draft' }))
      .none?
  end

  def imported?
    last_imported_at.present?
  end

  private

  def datapass_form_changed?
    datapass_form_uid_changed? || api_changed?
  end

  def keep_locked_datapass_form
    @datapass_form_change_refused = datapass_form_changed? && datapass_form_locked?
    restore_attributes(%w[api datapass_form_uid]) if @datapass_form_change_refused
  end

  def datapass_form_kept_once_imported
    errors.add(:base, :datapass_form_locked) if @datapass_form_change_refused || (datapass_form_changed? && datapass_form_locked?)
  end

  def editor_serves_api
    errors.add(:api, :not_served) if editor && !editor.serves_api?(api)
  end

  def datapass_form_with_scopes
    return if datapass_form_uid.blank? || errors.include?(:api)

    errors.add(:datapass_form_uid, :unknown) if datapass_form&.scopes.blank?
  end
end
