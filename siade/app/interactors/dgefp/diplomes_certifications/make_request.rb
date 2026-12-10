class DGEFP::DiplomesCertifications::MakeRequest < MockedInteractor
  MOCKING_PARAMS_KEYS = {
    nomNaissance: :nom_naissance,
    prenoms: :prenoms,
    anneeDateNaissance: :annee_date_naissance,
    moisDateNaissance: :mois_date_naissance,
    jourDateNaissance: :jour_date_naissance,
    sexeEtatCivil: :sexe_etat_civil,
    codeCogInseeCommuneNaissance: :code_cog_insee_commune_naissance
  }.freeze

  DATE_NAISSANCE_KEYS = %i[anneeDateNaissance moisDateNaissance jourDateNaissance].freeze

  protected

  def mocking_params
    MOCKING_PARAMS_KEYS.to_h { |mock_key, param_key|
      value = context.params[param_key]
      value = value.to_i if value.present? && DATE_NAISSANCE_KEYS.include?(mock_key)

      [mock_key, value]
    }.compact_blank
  end

  def request_uri
    fail NotImplementedError
  end

  def request_params
    fail NotImplementedError
  end
end
