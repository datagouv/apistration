class APIEntreprise::SIAFAssociationsProxyController < APIEntreprise::SIAFFondationsProxyController
  private

  def retriever
    ::MI::SIAF::AssociationsDownload
  end

  def organisme_param
    { rna: decrypted_params['rna'] }
  end
end
