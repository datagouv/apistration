class CNAV::AllocationSoutienFamilial::WithNIR < CNAV::AllocationSoutienFamilial
  organize CNAV::ValidateNIRParams, *CNAV::AllocationSoutienFamilial.organized.drop(1)
end
