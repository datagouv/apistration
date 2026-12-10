class MI::SIAF::Associations::BuildResource < MI::SIAF::BuildResource
  DISSOUTE = 'Dissoute'.freeze
  SIRET_FORMAT = /\A\d{14}\z/
  BLANK_SIRET = /\A0+\z/
  RNA_EMPTY_FIELD_MARKER = '_'.freeze

  SCOPE_SOCLE = 'associations_mi_siaf'.freeze
  SCOPE_COMPTES = 'associations_mi_siaf_comptes'.freeze
  SCOPE_FRAUDE = 'associations_mi_siaf_controle'.freeze

  SCOPE_PAR_NATURE_DE_PIECE = {
    'statuts' => SCOPE_SOCLE,
    'reglement_interieur' => SCOPE_SOCLE,
    'comptes' => SCOPE_COMPTES,
    'rapport_activite' => SCOPE_COMPTES
  }.freeze

  RNA_ADDRESS_FIELDS = {
    type_voie: 'typevoie',
    libelle_voie: 'libvoie',
    distribution: 'distrib',
    code_insee: 'codeinsee',
    code_postal: 'codepostal',
    commune: 'libcommune'
  }.freeze

  def self.natures_des_pieces
    AppConfig.yaml_file(Rails.root.join('config/data/mi/siaf/associations_natures_des_pieces.yml'))
  end

  protected

  def resource_attributes
    {
      identifiants:,
      identite:,
      activites:,
      utilite_publique: [],
      grande_capacite_juridique: [],
      filiation:,
      union: { type: nil, date_entree: nil, associations_membres: [] },
      liquidateur: { nom: nil, prenom: nil },
      dirigeants:,
      beneficiaires_effectifs:,
      personnes_morales_liees:,
      etablissements: [],
      situation_financiere:,
      patrimoine:,
      conformite_comptable: { en_regle: nil, exercices_transmis: [] },
      documents:,
      date_derniere_mise_a_jour: date(association['updatedAt'])
    }
  end

  private

  def identifiants
    {
      rna: association['id'],
      siren: siret&.first(9),
      siret_siege: siret
    }
  end

  def siret
    value = association['siret'].to_s

    value if value.match?(SIRET_FORMAT) && !value.match?(BLANK_SIRET)
  end

  def identite
    {
      nom: association['title'],
      etat: association['state'],
      service_instructeur:,
      date_creation: date(association['creationAt']),
      date_dissolution:,
      **duree_et_exercice,
      adresse_siege:,
      association_etrangere: nil,
      adresse_siege_etranger: nil,
      courriel: association['email'].presence,
      telephone: association['phone'].presence
    }
  end

  def duree_et_exercice
    {
      duree_determinee: association['dueDate'].present?,
      date_terme: date(association['dueDate']),
      cloture_exercice:
    }
  end

  def cloture_exercice
    super || { mois: nil, jour: nil }
  end

  def date_dissolution
    date(association['stateEffectiveAt']) if association['state'] == DISSOUTE
  end

  def adresse_siege
    {
      adresse_complete:,
      complement: rna_field(rna_address['complement']),
      numero_voie: rna_field("#{rna_address['numvoie']}#{rna_address['repetition']&.strip}"),
      **RNA_ADDRESS_FIELDS.transform_values { rna_field(rna_address[it]) }
    }
  end

  def adresse_complete
    association.dig('address', 'oneLine').to_s
      .split("\n")
      .filter_map { |line| rna_field(line) }
      .join(' ')
      .presence
  end

  def rna_field(value)
    value.to_s.delete_prefix(RNA_EMPTY_FIELD_MARKER).squish.presence
  end

  def rna_address
    @rna_address ||= association.dig('address', 'rnaAddress', 'rnaAddress').presence || unstructured_address
  end

  def unstructured_address
    track_unstructured_address if association.dig('address', 'oneLine').present?

    {}
  end

  def track_unstructured_address
    MonitoringService.instance.track_with_added_context(
      'warning',
      '[SIAF] Association address without its RNA structure',
      { rna: association['id'], address_keys: association['address'].keys }
    )
  end

  def activites
    {
      objet: association['socialObject'],
      objet_social1: {
        code: association['activityDomainCode'],
        libelle: association['activityDomainDescription']&.squish
      },
      domaines_interet_general:,
      activite_internationale_prevue_par_statuts: association['hasInternationalActivity']
    }
  end

  def personnes_morales_liees
    {
      fondees: [],
      siegeant: []
    }
  end

  def situation_financiere
    {
      annees_subventions_publiques: association['publicSubsidyYears'] || [],
      annees_liberalites: [],
      periodes_autorisation_appel_generosite_publique: [],
      comptes_annuels: [],
      annees_appel_generosite_publique: association['publicGenerosityYears'] || [],
      appels_generosite_publique: [],
      annees_financements_etrangers: association['foreignFinancingYears'] || [],
      financements_etrangers: [],
      activites_internationales: []
    }
  end

  def patrimoine
    {
      liberalites: [],
      biens_immobiliers: []
    }
  end

  def scope_document(nature)
    SCOPE_PAR_NATURE_DE_PIECE.fetch(nature, SCOPE_FRAUDE)
  end

  def type_organisme
    'association'
  end

  def association
    json_body
  end
end
