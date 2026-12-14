class EditorDelegationCampaign::Overview
  Row = Data.define(:request, :missing, :absent_from_last_import)

  def initialize(campaign)
    @campaign = campaign
  end

  def rows
    @rows ||= @campaign.editor_delegation_requests.with_attached_cadre_juridique_documents.order(:siret).map do |request|
      Row.new(request:, missing: request.missing_for_signature(campaign_data:), absent_from_last_import: request.absent_from_last_import?)
    end
  end

  def missing_counts
    rows.flat_map(&:missing).tally
  end

  def complete_count
    rows.count { |row| !row.request.superseded? && row.missing.empty? }
  end

  private

  def campaign_data
    @campaign_data ||= @campaign.datapass_data
  end
end
