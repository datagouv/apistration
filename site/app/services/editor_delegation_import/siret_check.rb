module EditorDelegationImport::SiretCheck
  FORMAT = /\A\d{14}\z/
  PLACEHOLDER = /\A0+\z/
  LA_POSTE_SIREN = '356000000'.freeze

  module_function

  def normalize(siret)
    siret.to_s.gsub(/[[:space:]]/, '')
  end

  def valid?(siret)
    FORMAT.match?(siret) && !PLACEHOLDER.match?(siret) && (luhn_valid?(siret) || la_poste?(siret))
  end

  def luhn_valid?(siret)
    (siret.chars.reverse.each_with_index.sum { |digit, index| index.odd? ? (digit.to_i * 2).digits.sum : digit.to_i } % 10).zero?
  end

  def la_poste?(siret)
    siret.start_with?(LA_POSTE_SIREN) && (siret.chars.sum(&:to_i) % 5).zero?
  end
end
