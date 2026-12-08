class APIEntreprise::MI::SIAF::AssociationsSerializer::V3 < APIEntreprise::V3AndMore::BaseSerializer
  attributes :identifiants,
    :identite,
    :activites

  meta do |association|
    { date_derniere_mise_a_jour: association.date_derniere_mise_a_jour }
  end
end
