class EditorDelegationCampaign::Overview
  Row = Data.define(:request, :missing, :contact_metier_asked, :absent_from_last_import)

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

  def missing_counts
    rows.flat_map(&:missing).tally
  end

  def contact_metier_asked_count
    rows.count(&:contact_metier_asked)
  end

  def complete_count
    rows.count { |row| !row.request.superseded? && row.missing.empty? }
  end

  private

  def campaign_data
    @campaign_data ||= @campaign.datapass_data
  end
end
