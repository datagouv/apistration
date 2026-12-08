class CNAV::AllocationRentreeScolaire::WithNIR < CNAV::AllocationRentreeScolaire
  organize CNAV::ValidateNIRParams, *CNAV::AllocationRentreeScolaire.organized.drop(1)
end
