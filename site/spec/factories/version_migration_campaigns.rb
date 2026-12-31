FactoryBot.define do
  factory :version_migration_campaign do
    admin factory: %i[user admin]
    api { 'entreprise' }
    endpoint_uid { 'insee/etablissements' }
    endpoint_title { 'Données établissement (v4)' }
    subject { 'Fin de la version 3' }
    body { 'Passez à la version 4.' }
  end

  factory :version_migration_notification do
    campaign factory: %i[version_migration_campaign]
    authorization_request
    reference { "Habilitation DataPass n° #{authorization_request.external_id}" }
    siret { authorization_request.siret }
    organization_name { authorization_request.organization_name }
    email { 'dsi@ville.fr' }
    calls { { 'v3' => 12 } }
  end
end
