class CNAV::QuotientFamilialV2::ValidateNIRParams < ValidateParamsOrganizer
  organize CNAV::ReplaceTypographicApostrophes,
    ValidateRecipient,
    CNAV::QuotientFamilialV2::ValidateYear,
    CNAV::QuotientFamilialV2::ValidateMonth,
    CNAV::QuotientFamilialV2::ValidatePeriod,
    CNAV::ValidateNIR,
    CNAV::ValidateRequestId,
    CNAV::ValidatePrenoms,
    Civility::ValidateNomNaissance
end
