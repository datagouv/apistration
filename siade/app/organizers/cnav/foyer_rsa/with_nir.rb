class CNAV::FoyerRSA::WithNIR < CNAV::FoyerRSA
  organize CNAV::ValidateNIRParams, *CNAV::FoyerRSA.organized.drop(1)
end
