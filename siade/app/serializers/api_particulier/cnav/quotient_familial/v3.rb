class APIParticulier::CNAV::QuotientFamilial::V3 < APIParticulier::V3AndMore::BaseSerializer
  attribute :quotient_familial, if: -> { scope?(:cnaf_quotient_familial) } do
    quotient_familial = data.quotient_familial

    quotient_familial.slice(:fournisseur, :valeur, :annee, :mois).merge(
      annee_calcul: quotient_familial[:annee_calcul] || quotient_familial[:annee_validite],
      mois_calcul: quotient_familial[:mois_calcul] || quotient_familial[:mois_validite]
    )
  end

  attribute :allocataires, if: -> { scope?(:cnaf_allocataires) }

  attribute :enfants, if: -> { scope?(:cnaf_enfants) }

  attribute :adresse, if: -> { scope?(:cnaf_adresse) }
end
