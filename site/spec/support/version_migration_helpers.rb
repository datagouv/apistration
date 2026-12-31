module VersionMigrationHelpers
  def habilitation(external_id, delegated_to: nil, technique: nil, demandeur: nil, **attributes)
    create(:authorization_request, :with_demandeur, external_id:, status: 'validated', demandeur: demandeur && create(:user, email: demandeur), **attributes).tap do |authorization_request|
      create(:user_authorization_request_role, :contact_technique, authorization_request:, user: User.find_by(email: technique) || create(:user, email: technique)) if technique
      create(:editor_delegation, editor: delegated_to, authorization_request:) if delegated_to
    end
  end

  def calls(authorization_request, count: 1, version: 'v3', called_at: 1.day.ago, **attributes)
    count.times do
      create(:access_log, token: nil, authorization_request_id: authorization_request.id, api_version: version, timestamp: called_at, status: '200', controller: 'api_entreprise/v3_and_more/insee/etablissements', **attributes)
    end
  end
end
