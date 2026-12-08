class MI::SIAF::Associations::BuildResource < MI::SIAF::BuildResource
  DISSOUTE = 'Dissoute'.freeze
  SIRET_FORMAT = /\A\d{14}\z/
  BLANK_SIRET = /\A0+\z/
  RNA_EMPTY_FIELD_MARKER = '_'.freeze

  RNA_ADDRESS_FIELDS = {
    type_voie: 'typevoie',
    libelle_voie: 'libvoie',
    distribution: 'distrib',
    code_insee: 'codeinsee',
    code_postal: 'codepostal',
    commune: 'libcommune'
  }.freeze

  protected

  def resource_attributes
    {
      identifiants:,
      identite:,
      activites:,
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
      adresse_siege:,
      courriel: association['email'].presence,
      telephone: association['phone'].presence
    }
  end

  def service_instructeur
    super if association['department'].present?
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
      }
    }
  end

  def association
    json_body
  end
end
