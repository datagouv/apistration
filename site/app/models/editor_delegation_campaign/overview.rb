class EditorDelegationCampaign::Overview
  Row = Data.define(:request, :missing, :contact_metier_asked, :absent_from_last_import)

  PER_PAGE = 50

  def initialize(campaign)
    @campaign = campaign
  end

  def rows
    @rows ||= @campaign.editor_delegation_requests.with_attached_cadre_juridique_documents.order(:siret).map do |request|
      Row.new(
        request:,
        missing: request.missing_for_signature(campaign_data:),
        contact_metier_asked: request.status == 'draft' && request.contact_metier_missing?(campaign_data:),
        absent_from_last_import: request.absent_from_last_import?
      )
    end
  end

  def page(number)
    Kaminari.paginate_array(rows).page(number).per(PER_PAGE)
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
    rows.count { |row| row.request.status == 'draft' && row.missing.empty? }
  end

  def submitted_count
    rows.count { |row| row.request.submitted? }
  end

  private

  def campaign_data
    @campaign_data ||= @campaign.datapass_data
  end
end
