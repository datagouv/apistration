class APIEntreprise::MI::SIAF::AssociationsDossiersSerializer::V3 < APIEntreprise::V3AndMore::BaseSerializer
  attribute :rna

  attribute :dossiers do
    next data.dossiers if scope?(:associations_mi_siaf_comptes)

    data.dossiers.map { |dossier| dossier.except(:date_decision_repressive) }
  end
end
