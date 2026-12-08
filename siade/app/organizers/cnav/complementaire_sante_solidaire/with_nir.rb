class CNAV::ComplementaireSanteSolidaire::WithNIR < CNAV::ComplementaireSanteSolidaire
  organize CNAV::ValidateNIRParams, *CNAV::ComplementaireSanteSolidaire.organized.drop(1)
end
