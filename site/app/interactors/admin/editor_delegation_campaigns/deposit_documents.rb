class Admin::EditorDelegationCampaigns::DepositDocuments < ApplicationInteractor
  def call
    context.outcomes = EditorDelegationDocuments::Deposit.new(context.editor_delegation_campaign, documents).call
    context.admin_after_attributes = context.outcomes.group_by(&:status).transform_values { |outcomes| outcomes.map(&:name) }
  end

  private

  def documents
    EditorDelegationDocuments::Upload.documents(context.files).presence || context.fail!(message: 'Aucun fichier déposé')
  rescue Zip::Error => e
    context.fail!(message: "Archive zip illisible : #{e.message}")
  end
end
