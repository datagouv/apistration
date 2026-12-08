class MI::SIAF::Fondations::BuildResource < MI::SIAF::BuildResource
  FONDATION_RECONNUE_UTILITE_PUBLIQUE = 'FRUP'.freeze
  FONDATION_ENTREPRISE = 'FE'.freeze
  FONDS_DE_DOTATION = 'FDD'.freeze

  SCOPE_SOCLE = 'fondations_mi_siaf'.freeze
  SCOPE_COMPTES = 'fondations_mi_siaf_comptes'.freeze
  SCOPE_FRAUDE = 'fondations_mi_siaf_controle'.freeze

  SCOPES_PAR_NATURE_DE_PIECE = {
    'statuts' => {
      FONDATION_RECONNUE_UTILITE_PUBLIQUE => SCOPE_SOCLE,
      FONDATION_ENTREPRISE => SCOPE_SOCLE,
      FONDS_DE_DOTATION => SCOPE_SOCLE
    },
    'reglement_interieur' => {
      FONDATION_RECONNUE_UTILITE_PUBLIQUE => SCOPE_SOCLE
    },
    'rapport_activite' => {
      FONDATION_RECONNUE_UTILITE_PUBLIQUE => SCOPE_SOCLE,
      FONDATION_ENTREPRISE => SCOPE_SOCLE,
      FONDS_DE_DOTATION => SCOPE_COMPTES
    },
    'comptes' => {
      FONDATION_RECONNUE_UTILITE_PUBLIQUE => SCOPE_COMPTES,
      FONDATION_ENTREPRISE => SCOPE_COMPTES,
      FONDS_DE_DOTATION => SCOPE_COMPTES
    }
  }.freeze

  def self.natures_des_pieces
    AppConfig.yaml_file(Rails.root.join('config/data/mi/siaf/fondations_natures_des_pieces.yml'))
  end

  protected

  def resource_attributes
    {
      identifiants:,
      identite:,
      activites:,
      filiation:,
      dirigeants:,
      beneficiaires_effectifs:,
      situation_financiere:,
      documents:
    }
  end

  private

  def identifiants
    {
      rnf: fondation['id'],
      siren: fondation['siret']&.first(9),
      siret_siege: fondation['siret']
    }
  end

  # rubocop:disable-next Metrics/AbcSize
  def identite
    {
      service_instructeur:,
      type_fondation: fondation['foundationType'],
      nom: fondation['title'],
      etat: fondation['state'],
      date_effet_etat: date(fondation['stateEffectiveAt']),
      date_creation: date(fondation['creationAt']),
      duree_determinee: fondation['dueDate'].present?,
      date_terme: date(fondation['dueDate']),
      cloture_exercice:,
      adresse_siege:,
      courriel: fondation['email'],
      telephone: fondation['phone']
    }
  end

  def adresse_siege
    address = fondation['address'] || {}
    ds_address = address['dsAddress'] || {}

    {
      adresse_complete: address['oneLine']&.squish,
      numero_voie: ds_address['streetNumber'],
      libelle_voie: ds_address['streetName'],
      code_insee: ds_address['cityCode'],
      code_postal: ds_address['postalCode'],
      commune: ds_address['cityName'],
      pays: ds_address['countryName']
    }
  end

  def activites
    {
      objet: fondation['socialObject'],
      domaines_interet_general:,
      activite_internationale_prevue_par_statuts: fondation['hasInternationalActivity']
    }
  end

  def situation_financiere
    {
      annees_subventions_publiques: fondation['publicSubsidyYears'] || [],
      annees_appel_generosite_publique: fondation['publicGenerosityYears'] || [],
      annees_financements_etrangers: fondation['foreignFinancingYears'] || []
    }
  end

  def documents
    (fondation['files'] || []).filter_map do |file|
      nature = nature_document(file)

      next signaler_piece_inconnue(file) if nature.nil?

      document(file, nature)
    end
  end

  def document(file, nature)
    {
      id: file['id'],
      type: file['typeFile'],
      nom_original: file['originalName'],
      type_mime: file['mimeType'],
      taille: file['byteSize'],
      date_effet: date(file['effectiveAt']),
      date_depot: date(file['uploadedAt']),
      scope: SCOPES_PAR_NATURE_DE_PIECE.dig(nature, fondation['foundationType']) || SCOPE_FRAUDE
    }
  end

  def nature_document(file)
    self.class.natures_des_pieces.dig(file['typeFile'], nom_normalise(file['name']))
  end

  def nom_normalise(name)
    I18n.transliterate(name.to_s).downcase.gsub(/[^a-z]+/, ' ').squish
  end

  def signaler_piece_inconnue(file)
    MonitoringService.instance.track(
      'warning',
      "[SIAF] Fondation attachment not served, unknown to the access table: #{file['typeFile'].inspect} #{nom_normalise(file['name']).inspect}",
      fingerprint: ['siaf-fondations-unknown-attachment', file['typeFile'], nom_normalise(file['name'])]
    )

    nil
  end

  def fondation
    json_body
  end
end
