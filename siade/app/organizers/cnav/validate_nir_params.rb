class CNAV::ValidateNIRParams < ValidateParamsOrganizer
  organize CNAV::ReplaceTypographicApostrophes,
    ValidateRecipient,
    CNAV::ValidateNIR,
    CNAV::ValidateRequestId,
    CNAV::ValidatePrenoms,
    Civility::ValidateNomNaissance
end
