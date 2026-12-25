class EditorDelegationImport::Analysis
  REQUIRED_COLUMNS = %w[siret contact_email].freeze
  KNOWN_COLUMNS = (REQUIRED_COLUMNS + EditorDelegationRequest::IMPORTED_DATA_ATTRIBUTES).freeze
  STATUSES = %w[create update submitted existing_authorization closed duplicate rejected].freeze
  UNCREATABLE_INSEE_STATES = { 'closed' => 'closed_establishment', 'not_found' => 'unknown_to_insee' }.freeze
  ENDED_STATUSES = %w[archived revoked].freeze
  FIRST_LINE = 2

  Row = Data.define(:line, :siret, :contact_email, :data, :status, :reason, :request) do
    def importable?
      %w[create update].include?(status)
    end
  end

  attr_reader :campaign

  def initialize(campaign, csv_rows, verified: false)
    @campaign = campaign
    @csv_rows = csv_rows
    @verified = verified
  end

  def error
    return I18n.t('editor_delegation_import.errors.empty') if @csv_rows.empty?
    return I18n.t('editor_delegation_import.errors.missing_columns', columns: missing_columns.join(', ')) if missing_columns.any?

    I18n.t('editor_delegation_import.errors.unknown_columns', columns: unknown_columns.join(', ')) if unknown_columns.any?
  end

  def rows
    @rows ||= classify_rows
  end

  def rows_with(status)
    rows.select { |row| row.status == status }
  end

  def counts
    STATUSES.index_with { |status| rows_with(status).size }
  end

  def importable_rows
    rows.select(&:importable?)
  end

  def inactive_at_insee_rows
    rows.select { |row| row.status == 'closed' || (row.status != 'duplicate' && row.request && organizations[row.siret]&.inactive_at_insee?) }
  end

  def organization(siret)
    organizations[siret]
  end

  def present_requests
    campaign_requests.values
  end

  def absent_requests
    campaign.editor_delegation_requests.where.not(siret: rows.map(&:siret)).order(:siret)
  end

  def without_data_protection_officer_count
    importable_rows.count { |row| campaign_data.merge(row.data).slice(*EditorDelegationRequest::DATA_PROTECTION_OFFICER_ATTRIBUTES).compact_blank.empty? }
  end

  def without_contact_metier_count
    importable_rows.count { |row| campaign_data.merge(row.data).values_at(*EditorDelegationRequest::CONTACT_METIER_ATTRIBUTES).any?(&:blank?) }
  end

  def batch_sizes
    importable_rows.group_by(&:contact_email).values.map(&:size).tally.sort.to_h
  end

  private

  def campaign_data
    @campaign_data ||= campaign.datapass_data
  end

  def columns
    @columns ||= @csv_rows.flat_map { |row| row.compact_blank.keys }.uniq
  end

  def missing_columns
    REQUIRED_COLUMNS - @csv_rows.first.keys
  end

  def unknown_columns
    (columns - KNOWN_COLUMNS).map { |column| column || I18n.t('editor_delegation_import.errors.column_without_header') }
  end

  def classify_rows
    seen = Set.new

    @csv_rows.each_with_index.map do |csv_row, index|
      siret = EditorDelegationImport::SiretCheck.normalize(csv_row['siret'])
      row = build_row(index + FIRST_LINE, siret, csv_row)

      next row.with(status: 'duplicate', reason: nil) if row.status != 'rejected' && !seen.add?(siret)

      row
    end
  end

  def build_row(line, siret, csv_row)
    attributes = { line:, siret:, contact_email: csv_row['contact_email']&.downcase, data: csv_row.slice(*EditorDelegationRequest::IMPORTED_DATA_ATTRIBUTES).compact_blank }
    reason = rejection_reason(siret, attributes[:contact_email])

    return Row.new(**attributes, status: 'rejected', reason:, request: nil) if reason

    Row.new(**attributes, **classification(siret))
  end

  def rejection_reason(siret, contact_email)
    return 'invalid_siret' unless EditorDelegationImport::SiretCheck.valid?(siret)
    return 'missing_contact_email' if contact_email.blank?

    'invalid_contact_email' unless URI::MailTo::EMAIL_REGEXP.match?(contact_email)
  end

  def classification(siret)
    request = campaign_requests[siret]
    return { status: 'existing_authorization', reason: 'superseded', request: nil } if request&.superseded?
    return { status: request.submitted? ? 'submitted' : 'update', reason: nil, request: } if request
    return { status: 'existing_authorization', reason: existing_authorizations[siret], request: nil } if existing_authorizations.key?(siret)

    insee_classification(siret)
  end

  def insee_classification(siret)
    state = organizations[siret]&.insee_state || 'unknown'
    return { status: 'closed', reason: UNCREATABLE_INSEE_STATES[state], request: nil } if UNCREATABLE_INSEE_STATES.key?(state)
    return { status: 'closed', reason: 'insee_unverified', request: nil } if @verified && state == 'unknown'

    { status: 'create', reason: nil, request: nil }
  end

  def organizations
    @organizations ||= Organization.where(siret: file_sirets).index_by(&:siret)
  end

  def campaign_requests
    @campaign_requests ||= campaign.editor_delegation_requests.where(siret: file_sirets).index_by(&:siret)
  end

  def existing_authorizations
    @existing_authorizations ||= sirets_with_authorization_for_use_case.index_with { 'authorization_for_use_case' }
      .merge(sirets_with_active_delegation.index_with { 'active_delegation' })
  end

  def sirets_with_active_delegation
    authorization_requests_outside_campaign(ENDED_STATUSES)
      .where(id: EditorDelegation.active.where(editor_id: campaign.editor_id).select(:authorization_request_id))
      .distinct.pluck(:siret)
  end

  def sirets_with_authorization_for_use_case
    authorization_requests_outside_campaign(ENDED_STATUSES + %w[refused])
      .where(demarche: campaign.form_uids_of_use_case)
      .distinct.pluck(:siret)
  end

  def authorization_requests_outside_campaign(ended_statuses)
    AuthorizationRequest.where(status: nil).or(AuthorizationRequest.where.not(status: ended_statuses))
      .where(siret: file_sirets)
      .where.not(id: campaign.editor_delegation_requests.select(:authorization_request_id))
  end

  def file_sirets
    @file_sirets ||= @csv_rows.map { |row| EditorDelegationImport::SiretCheck.normalize(row['siret']) }.uniq
  end
end
