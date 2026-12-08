class CNAV::QuotientFamilialV2::WithNIR < CNAV::QuotientFamilialV2
  organize CNAV::QuotientFamilialV2::ValidateNIRParams,
    *CNAV::QuotientFamilialV2.organized.drop(1)
end
