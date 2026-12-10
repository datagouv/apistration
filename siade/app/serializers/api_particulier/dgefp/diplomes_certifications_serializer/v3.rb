class APIParticulier::DGEFP::DiplomesCertificationsSerializer::V3 < APIParticulier::V3AndMore::BaseSerializer
  DIPLOME_OU_CERTIFICATION_ATTRIBUTES = %i[
    code_certification
    libelle_certification
    type_certification
    niveau_certification
    type_diplome
    libelle_diplome
    date_debut_validite
    date_fin_validite
    mention
    certificateur
  ].freeze

  attribute :diplomes_et_certifications, if: -> { scope?(:dgefp_diplomes_certifications) } do
    data.diplomes_et_certifications.map do |diplome_ou_certification|
      diplome_ou_certification.slice(*DIPLOME_OU_CERTIFICATION_ATTRIBUTES)
    end
  end
end
