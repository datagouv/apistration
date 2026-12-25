class EditorDelegationBatch
  SMALL_SIZE = 10

  attr_reader :editor_delegation_campaign, :contact_email

  delegate :editor, :api, :datapass_form_name, to: :editor_delegation_campaign

  def self.of(editor_delegation_request)
    new(editor_delegation_request.editor_delegation_campaign, editor_delegation_request.contact_email)
  end

  def initialize(editor_delegation_campaign, contact_email)
    @editor_delegation_campaign = editor_delegation_campaign
    @contact_email = contact_email
  end

  def requests
    editor_delegation_campaign.editor_delegation_requests.not_superseded.where(contact_email:).order(:siret)
  end

  def pending_requests
    @pending_requests ||= unsubmitted_requests - inactive_at_insee_requests - missing_document_requests
  end

  def inactive_at_insee_requests
    @inactive_at_insee_requests ||= unsubmitted_requests.select { |request| inactive_at_insee?(request) }
  end

  def missing_document_requests
    @missing_document_requests ||= (unsubmitted_requests - inactive_at_insee_requests).select(&:missing_cadre_juridique_document?)
  end

  def requests_without_contact_metier
    pending_requests.select { |request| request.contact_metier_missing?(campaign_data: datapass_data) }
  end

  def requests_asking_contact_metier
    @requests_asking_contact_metier ||= pending_requests.select { |request| request.asks_contact_metier?(campaign_data: datapass_data) }
  end

  def request_asking_contact_metier(siret)
    requests_asking_contact_metier.find { |request| request.siret == siret }
  end

  def contact_metier_shared_form?
    contacts = requests_asking_contact_metier.map(&:signatory_contact_metier).compact_blank

    contacts.empty? || (contacts.uniq.one? && requests_without_contact_metier.none?)
  end

  def contact_metier_form(requests = requests_asking_contact_metier)
    EditorDelegationRequest::ContactMetierForm.for(requests, campaign_data: datapass_data)
  end

  def update_contact_metier(form, requests = requests_asking_contact_metier)
    return false unless form.valid?

    EditorDelegationRequest.transaction { requests.each { |request| request.update!(signatory_contact_metier: form.values) } }
  end

  def submitted_requests
    requests.where.not(submitted_at: nil).includes(:submitted_by_user)
  end

  def signatory?(user)
    user.present? && user.email.to_s.strip.downcase == contact_email
  end

  def organizations
    @organizations ||= pending_requests
      .group_by { |request| request.siret.first(9) }
      .map { |siren, requests| Organization.new(siren, requests, establishments) }
  end

  def organization(siren)
    organizations.find { |organization| organization.siren == siren }
  end

  def organizations_without_data_protection_officer
    organizations.reject(&:data_protection_officer_complete?)
  end

  def common_data_protection_officer
    officers = organizations.map(&:data_protection_officer).uniq

    officers.first if officers.one? && organizations.first.data_protection_officer_complete?
  end

  def data_protection_officer_shared_form?
    return @data_protection_officer_shared_form if defined?(@data_protection_officer_shared_form)

    @data_protection_officer_shared_form = organizations.one? || organizations.none?(&:data_protection_officer?)
  end

  def data_protection_officer_form
    organizations.one? ? organizations.first.data_protection_officer_form : pending_requests.first
  end

  def data_protection_officer_from_cnil?
    organizations.one? && organizations.first.data_protection_officer_from_cnil?
  end

  def update_data_protection_officer(attributes)
    pending_requests.each { |request| request.data_protection_officer = attributes }
    return false unless pending_requests.first.valid?(:data_protection_officer)

    EditorDelegationRequest.transaction { pending_requests.each(&:save!) }
  end

  def small?
    pending_requests.size <= SMALL_SIZE
  end

  def single?
    pending_requests.one?
  end

  def cadre_juridique_documents?
    return @cadre_juridique_documents if defined?(@cadre_juridique_documents)

    @cadre_juridique_documents = requests.joins(:cadre_juridique_documents_attachments).exists?
    preload_cadre_juridique_documents if @cadre_juridique_documents
    @cadre_juridique_documents
  end

  def cadre_juridique_document(id)
    ActiveStorage::Attachment.find_by!(id:, name: 'cadre_juridique_documents', record_type: 'EditorDelegationRequest', record_id: requests.select(:id))
  end

  def scopes_by_group
    values = Array(datapass_data['scopes'])
    known = scope_catalogue.select { |scope| values.include?(scope.value) }
    unknown = values - known.map(&:value)

    group_scopes(known).merge(unknown.any? ? { 'Autres données' => unknown.map { |value| [value, value] } } : {})
  end

  def establishment(siret)
    establishments[siret]
  end

  def masked_contact_email
    local, domain = contact_email.split('@', 2)

    "#{local.to_s.split('.').map { |part| "#{part.first}***" }.join('.')}@#{domain}"
  end

  def datapass_data
    @datapass_data ||= editor_delegation_campaign.datapass_data
  end

  def contact(kind)
    attributes = EditorDelegationRequest::CONTACT_FIELDS.map { |field| "#{kind}_#{field}" }
    contacts = pending_requests.map { |request| datapass_data.slice(*attributes).merge(request.datapass_contacts.slice(*attributes), request.contact_metier(campaign_data: datapass_data).slice(*attributes)) }.uniq

    contacts.first if contacts.one?
  end

  def establishment_contacts?
    pending_requests.any? { |request| request.datapass_contacts.any? || request.signatory_contact_metier.present? }
  end

  private

  def scope_catalogue
    DatapassReferential.new(api).scopes or raise EditorDelegationCampaign::DatapassFormUnavailable
  end

  def group_scopes(scopes)
    scopes.group_by(&:group).transform_values { |grouped| grouped.map { |scope| [scope.label, scope.value] } }
  end

  def preload_cadre_juridique_documents
    ActiveRecord::Associations::Preloader.new(records: pending_requests, associations: { cadre_juridique_documents_attachments: :blob }).call
  end

  def unsubmitted_requests
    @unsubmitted_requests ||= requests.not_submitted.includes(:editor_delegation_campaign, :cadre_juridique_documents_attachments).to_a
  end

  def inactive_at_insee?(request)
    establishments[request.siret]&.inactive_at_insee? || false
  end

  def establishments
    @establishments ||= ::Organization.where(siret: requests.select(:siret)).index_by(&:siret)
  end
end
