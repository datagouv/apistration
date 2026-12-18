class Organization < ApplicationRecord
  INSEE_PAYLOAD_FRESHNESS = 24.hours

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

  def insee_payload_value(*keys)
    keys.reduce(insee_payload) do |node, key|
      Hash.try_convert(node)&.fetch(key, nil)
    end
  end
end
