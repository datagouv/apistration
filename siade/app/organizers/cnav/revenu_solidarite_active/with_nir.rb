class CNAV::RevenuSolidariteActive::WithNIR < CNAV::RevenuSolidariteActive
  organize CNAV::ValidateNIRParams, *CNAV::RevenuSolidariteActive.organized.drop(1)
end
