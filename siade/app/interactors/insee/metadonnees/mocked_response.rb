class INSEE::Metadonnees::MockedResponse
  COMMUNES = [
    { code: '42218', intitule: 'Saint-Étienne' },
    { code: '59350', intitule: 'Lille' },
    { code: '67482', intitule: 'Strasbourg' },
    { code: '69123', intitule: 'Lyon' },
    { code: '77373', intitule: 'Pontault-Combault' },
    { code: '78646', intitule: 'Versailles' },
    { code: '92073', intitule: 'Suresnes' },
    { code: '93008', intitule: 'Bobigny' },
    { code: '93010', intitule: 'Bondy' },
    { code: '95018', intitule: 'Argenteuil' },
    { code: '95277', intitule: 'Gonesse' },
    { code: '97120', intitule: 'Pointe-à-Pitre' },
    { code: '97206', intitule: 'Le Diamant' }
  ].freeze

  def initialize(nom_commune)
    @nom_commune = normalize(nom_commune)
  end

  def code
    communes.any? ? '200' : '404'
  end

  def body
    communes.any? ? communes.to_json : ''
  end

  def to_hash
    {}
  end

  private

  def communes
    @communes ||= COMMUNES.select { |commune| normalize(commune[:intitule]) == @nom_commune }
  end

  def normalize(name)
    I18n.transliterate(name.to_s).downcase
  end
end
