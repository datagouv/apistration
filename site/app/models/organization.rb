class Organization < ApplicationRecord
  INSEE_PAYLOAD_FRESHNESS = 24.hours
  INSEE_STATES = { 'A' => 'open', 'F' => 'closed' }.freeze
  INACTIVE_INSEE_STATES = %w[closed not_found].freeze

  has_many :authorization_requests,
    foreign_key: :siret,
    inverse_of: :organization,
    dependent: nil

  validates :siret,
    presence: true,
    uniqueness: true,
    format: { with: /\A\d{14}\z/ }

  def refresh_insee_payload!
    return if insee_payload_fresh?

    update!(insee_payload: INSEESireneAPIClient.new.etablissement(siret:), insee_not_found: false, last_insee_payload_updated_at: Time.current)
  rescue INSEESireneAPIClient::EntityNotFoundError
    update!(insee_not_found: true, last_insee_payload_updated_at: Time.current)
  end

  def insee_payload_fresh?
    last_insee_payload_updated_at.present? && last_insee_payload_updated_at > INSEE_PAYLOAD_FRESHNESS.ago
  end

  def insee_state
    return 'not_found' if insee_not_found
    return 'unknown' unless insee_payload_value('etablissement', 'siret') == siret

    INSEE_STATES.fetch(current_insee_period.to_h['etatAdministratifEtablissement'], 'unknown')
  end

  def inactive_at_insee?
    INACTIVE_INSEE_STATES.include?(insee_state)
  end

  def insee_closed_on
    return unless insee_state == 'closed'

    closing_period = insee_periods.take_while { |period| period['etatAdministratifEtablissement'] == 'F' }.last
    Date.iso8601(closing_period['dateDebut'].to_s)
  rescue Date::Error
    nil
  end

  def display_name
    [*current_insee_period.to_h.values_at('enseigne1Etablissement', 'denominationUsuelleEtablissement'), denomination].compact_blank.first
  end

  def denomination
    insee_payload_value('etablissement', 'uniteLegale', 'denominationUniteLegale')
  end

  def code_commune_etablissement
    insee_payload_value('etablissement', 'adresseEtablissement', 'codeCommuneEtablissement')
  end

  def code_postal_etablissement
    insee_payload_value('etablissement', 'adresseEtablissement', 'codePostalEtablissement')
  end

  def address
    address = insee_payload_value('etablissement', 'adresseEtablissement') || {}

    [
      address.values_at('numeroVoieEtablissement', 'typeVoieEtablissement', 'libelleVoieEtablissement').compact.join(' '),
      address.values_at('codePostalEtablissement', 'libelleCommuneEtablissement').compact.join(' ')
    ].compact_blank.join(', ').presence
  end

  def naf_code
    insee_payload_value('etablissement', 'uniteLegale', 'activitePrincipaleUniteLegale')
  end

  private

  def current_insee_period
    Hash.try_convert(Array(insee_payload_value('etablissement', 'periodesEtablissement')).first)
  end

  def insee_periods
    Array(insee_payload_value('etablissement', 'periodesEtablissement')).filter_map { |period| Hash.try_convert(period) }
  end

  def insee_payload_value(*keys)
    keys.reduce(insee_payload) do |node, key|
      Hash.try_convert(node)&.fetch(key, nil)
    end
  end
end
