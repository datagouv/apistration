class DGFIPTVAError < AbstractSpecificProviderError
  def provider_name
    'DGFIP - TVA'
  end

  def subcode_config
    {
      empty_table: '501'
    }
  end
end
