class MESRI::StudentStatus::BuildResource < BuildResource
  REGIME_FORMATION_INITIALE = 'formation initiale'.freeze
  REGIME_FORMATION_INITIALE_HORS_APPRENTISSAGE = 'formation initiale hors apprentissage'.freeze
  REGIME_REPRISE_ETUDES_NON_FINANCEE_SANS_CONVENTION = 'reprise d\'études non financée sans convention'.freeze
  REGIME_CONTRAT_APPRENTISSAGE = 'contrat d\'apprentissage'.freeze
  REGIME_FORMATION_CONTINUE = 'formation continue'.freeze
  REGIME_FORMATION_CONTINUE_HORS_CONTRAT_PROFESSIONNEL = 'formation continue hors contrat professionnel'.freeze
  REGIME_CONTRAT_PROFESSIONNALISATION = 'contrat de professionnalisation'.freeze

  REGIME_TO_CODE_FORMATION = {
    REGIME_FORMATION_INITIALE => 'RF1',
    REGIME_FORMATION_INITIALE_HORS_APPRENTISSAGE => 'RF2',
    REGIME_REPRISE_ETUDES_NON_FINANCEE_SANS_CONVENTION => 'RF3',
    REGIME_CONTRAT_APPRENTISSAGE => 'RF4',
    REGIME_FORMATION_CONTINUE => 'RF5',
    REGIME_FORMATION_CONTINUE_HORS_CONTRAT_PROFESSIONNEL => 'RF6',
    REGIME_CONTRAT_PROFESSIONNALISATION => 'RF7'
  }.freeze

  CURSUS_TO_LIBELLE = {
    'L' => 'Licence',
    'M' => 'Master',
    'D' => 'Doctorat',
    'X' => 'Autre situation'
  }.freeze

  DIPLOME_CODE_LENGTH_TO_NOMENCLATURE = {
    7 => { type: 'SISE', table: :n_diplome_sise },
    11 => { type: 'MEFSTAT11', table: :v_mef_stat_11 }
  }.freeze

  def resource_attributes
    {
      ine: json_body['ine'],
      identite: {
        nom_naissance: json_body['nomFamille'],
        prenom: json_body['prenom'],
        date_naissance: json_body['dateNaissance']
      },
      admissions: build_admissions
    }
  end

  private

  def build_admissions
    (json_body['inscriptions'] || []).map do |inscription_payload|
      build_admission(inscription_payload)
    end
  end

  def build_admission(inscription_payload)
    {
      date_debut: format_date(inscription_payload['dateDebutInscription']),
      date_fin: format_date(inscription_payload['dateFinInscription']),
      est_inscrit: inscription_payload['statut'] == 'inscrit',
      regime_formation: build_regime_formation(inscription_payload['regime']),
      code_cog_insee_commune: inscription_payload['codeCommune'],
      etablissement_etudes: {
        uai: inscription_payload['etablissement']['uai'],
        nom: inscription_payload['etablissement']['nomEtablissement']
      },
      formation: build_formation(inscription_payload)
    }
  end

  def build_formation(inscription_payload)
    {
      cursus: build_cursus(formation_value(inscription_payload, 'cursus')),
      diplome: build_diplome(formation_value(inscription_payload, 'diplome')),
      annee_formation: build_annee_formation(formation_value(inscription_payload, 'niveauDiplome'))
    }
  end

  def formation_value(inscription_payload, key)
    inscription_payload[key].to_s.presence
  end

  def build_cursus(code)
    track_invalid_formation_value('Unknown cursus code', cursus: code) unless code.nil? || CURSUS_TO_LIBELLE.key?(code)

    {
      code:,
      libelle: CURSUS_TO_LIBELLE[code]
    }
  end

  def build_diplome(code)
    nomenclature = DIPLOME_CODE_LENGTH_TO_NOMENCLATURE[code.to_s.length]

    track_invalid_formation_value('Diploma code with unexpected length', diplome: code) unless code.nil? || nomenclature

    {
      code:,
      type: nomenclature&.fetch(:type),
      libelle: nomenclature && diplome_libelle(code, nomenclature)
    }
  end

  def diplome_libelle(code, nomenclature)
    libelle = BCN::Nomenclature.new(nomenclature[:table]).libelle(code)

    track_invalid_formation_value('Diploma code missing from BCN nomenclature', diplome: code, type: nomenclature[:type]) if libelle.nil?

    libelle
  end

  def build_annee_formation(value)
    return if value.nil?

    if value.match?(/\A\d+\z/)
      value.to_i
    else
      track_invalid_formation_value('Non numeric niveauDiplome', niveau_diplome: value)
      nil
    end
  end

  def track_invalid_formation_value(message, context)
    MonitoringService.instance.track_with_added_context(
      'warning',
      "[MESRI] #{message}",
      context
    )
  end

  def build_regime_formation(libelle)
    track_unknown_regime(libelle) unless REGIME_TO_CODE_FORMATION.key?(libelle)

    {
      libelle:,
      code: REGIME_TO_CODE_FORMATION[libelle]
    }
  end

  def track_unknown_regime(libelle)
    MonitoringService.instance.track_with_added_context(
      'warning',
      '[MESRI] Unknown training regime label',
      { regime: libelle }
    )
  end

  def format_date(date)
    if date.blank?
      date
    else
      Date.parse(date).to_s
    end
  end
end
