class CNAV::PrimeActivite::WithNIR < CNAV::PrimeActivite
  organize CNAV::ValidateNIRParams, *CNAV::PrimeActivite.organized.drop(1)
end
