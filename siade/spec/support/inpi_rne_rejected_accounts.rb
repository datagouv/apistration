module INPIRNERejectedAccounts
  def self.lift!
    authenticators.each(&:lift_rejections!)
  end

  def self.authenticators
    @authenticators ||= INPI::RNE::Authenticate::ACCOUNT_POOLS.map do |pool|
      INPI::RNE::Authenticate.new(params: { inpi_rne_account_pool: pool })
    end
  end
end
