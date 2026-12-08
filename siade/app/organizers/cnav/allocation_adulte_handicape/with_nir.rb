class CNAV::AllocationAdulteHandicape::WithNIR < CNAV::AllocationAdulteHandicape
  organize CNAV::ValidateNIRParams, *CNAV::AllocationAdulteHandicape.organized.drop(1)
end
