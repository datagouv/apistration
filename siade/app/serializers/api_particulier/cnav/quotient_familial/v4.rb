class APIParticulier::CNAV::QuotientFamilial::V4 < APIParticulier::CNAV::QuotientFamilial::V3
  attribute :quotient_familial, if: -> { scope?(:cnaf_quotient_familial) }
end
