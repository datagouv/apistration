class CNAV::AllocationEnfantHandicape::WithNIR < CNAV::AllocationEnfantHandicape
  organize CNAV::ValidateNIRParams, *CNAV::AllocationEnfantHandicape.organized.drop(1)
end
