class EditorDelegationCampaign::Overview
  Row = Data.define(:request, :organization, :missing, :contact_metier_asked, :absent_from_last_import) do
    def insee_state
      organization&.insee_state || 'unknown'
    end

    def closed_at_insee?
      organization&.inactive_at_insee? || false
    end
  end

  PER_PAGE = 50

  def initialize(campaign)
    @campaign = campaign
  end

  def rows
    @rows ||= @campaign.editor_delegation_requests.includes(:authorization_request).with_attached_cadre_juridique_documents.order(:siret).map do |request|
      row(request, organizations[request.siret])
    end
  end

  def page(number, filter)
    kept_rows = Kaminari.paginate_array(rows.select { |row| filter.keeps?(row) })
    requested = kept_rows.page(number).per(PER_PAGE)
    requested.out_of_range? ? kept_rows.page(requested.total_pages).per(PER_PAGE) : requested
  end

  def missing_counts
    rows.flat_map(&:missing).tally
  end

  def contact_metier_asked_count
    rows.count(&:contact_metier_asked)
  end

  def data_protection_officer_from_cnil_count
    rows.count { |row| row.request.data_protection_officer_from_cnil }
  end

  def ready_count
    rows.count { |row| row.request.status == 'draft' && row.missing.empty? && !row.closed_at_insee? }
  end

  def closed_at_insee_count
    rows.count(&:closed_at_insee?)
  end

  def submitted_count
    rows.count { |row| row.request.submitted? }
  end

  private

  def row(request, organization)
    inactive_at_insee = organization&.inactive_at_insee? || false

    Row.new(
      request:,
      organization:,
      missing: inactive_at_insee ? [] : request.missing_for_signature(campaign_data:),
      contact_metier_asked: !inactive_at_insee && request.status == 'draft' && request.contact_metier_missing?(campaign_data:),
      absent_from_last_import: request.absent_from_last_import?
    )
  end

  def organizations
    @organizations ||= Organization.where(siret: @campaign.editor_delegation_requests.select(:siret)).index_by(&:siret)
  end

  def campaign_data
    @campaign_data ||= @campaign.datapass_data
  end
end
