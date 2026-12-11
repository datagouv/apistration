class MI::SIAF::BuildResource < BuildResource
  DOMAINES_INTERET_GENERAL = [
    'Culturel',
    "Défense de l'environnement naturel",
    'Diffusion de la culture, de la langue et des connaissances scientifiques françaises',
    'Éducatif',
    'Familial',
    'Humanitaire',
    'Mise en valeur du patrimoine artistique',
    'Scientifique',
    'Social',
    'Sportif'
  ].freeze

  NATURE_NON_DIFFUSEE = 'non_diffusee'.freeze

  DOMAINE_INTERET_GENERAL_PATTERN = /\s*((?:#{Regexp.union(DOMAINES_INTERET_GENERAL).source})(?=\s*(?:,|\z))|[^,]+)/

  def self.departements
    AppConfig.yaml_file(Rails.root.join('config/data/insee/departements.yml'))
  end

  private

  def service_instructeur
    {
      code: json_body['department'],
      libelle: self.class.departements[json_body['department']]
    }
  end

  def etat
    {
      statut: json_body['state'],
      date_effet: date(json_body['stateEffectiveAt'])
    }
  end

  def duree
    {
      determinee: json_body['dueDate'].present?,
      date_terme: date(json_body['dueDate'])
    }
  end

  def date(iso8601_timestamp)
    return if iso8601_timestamp.blank?

    Date.parse(iso8601_timestamp)
  end

  def cloture_exercice
    fiscal_end_at = date(json_body['fiscalEndAt'])

    {
      mois: fiscal_end_at&.month,
      jour: fiscal_end_at&.day
    }
  end

  def domaines_interet_general
    json_body['generalInterestDomain'].to_s.scan(DOMAINE_INTERET_GENERAL_PATTERN).flatten.map(&:strip).compact_blank
  end

  def filiation
    lineage = json_body['fromLineage']

    return [] if lineage.blank?

    organismes = lineage['organismes'].presence || [{}]

    organismes.map do |organisme|
      {
        type_operation: lineage['type'],
        identifiant: organisme['publicId']
      }
    end
  end

  def dirigeants
    personnes
      .select { |personne| en_fonction?(personne) }
      .map { |personne| dirigeant(personne) }
  end

  def en_fonction?(personne)
    entree = date(personne['entryAt'])
    sortie = date(personne['exitAt'])

    (entree.nil? || entree <= Date.current) && (sortie.nil? || sortie > Date.current)
  end

  def beneficiaires_effectifs
    personnes.map do |personne|
      dirigeant(personne).merge(
        date_naissance: date(personne['bornAt']),
        nationalite: personne['nationality'],
        pays_residence: personne['residenceCountry'],
        profession: personne['profession'],
        date_entree_fonction: date(personne['entryAt']),
        date_sortie_fonction: date(personne['exitAt']),
        fondateur: personne['isFounder'],
        adresse_domiciliation: adresse_domiciliation(personne)
      )
    end
  end

  def dirigeant(personne)
    {
      nom: personne['lastName'],
      prenom: personne['firstName'],
      fonction: personne['jobPosition'],
      qualite: personne['quality']
    }
  end

  def adresse_domiciliation(personne)
    address = personne['address'] || {}

    {
      adresse_complete: address['oneLine']&.squish,
      pays: address.dig('dsAddress', 'countryName')
    }
  end

  def personnes
    json_body['persons'] || []
  end

  def documents
    (json_body['files'] || []).filter_map do |file|
      nature = nature_document(file)

      next if nature == NATURE_NON_DIFFUSEE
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
      scope: scope_document(nature)
    }
  end

  def nature_document(file)
    self.class.natures_des_pieces.dig(file['typeFile'], nom_normalise(file['name']))
  end

  def nom_normalise(name)
    I18n.transliterate(name.to_s).downcase.gsub(/[^a-z]+/, ' ').squish
  end

  def signaler_piece_inconnue(file)
    libelle = [file['typeFile'], nom_normalise(file['name'])]
    fingerprint = ["siaf-#{type_organisme}s-unknown-attachment", *libelle]

    return unless premier_signalement_du_jour?(fingerprint)

    MonitoringService.instance.track(
      'warning',
      "[SIAF] #{type_organisme.capitalize} attachment not served, unknown to the access table: #{libelle.map(&:inspect).join(' ')}",
      fingerprint:
    )

    nil
  end

  def premier_signalement_du_jour?(fingerprint)
    Rails.cache.write(fingerprint.join(':'), true, expires_in: 1.day, unless_exist: true)
  end

  def scope_document(_nature)
    fail NotImplementedError
  end

  def type_organisme
    fail NotImplementedError
  end
end
