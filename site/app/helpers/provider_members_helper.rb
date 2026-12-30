module ProviderMembersHelper
  def provider_member_removal_confirmation(member, provider)
    question = "Retirer #{member.email} du fournisseur #{provider.name} ?"

    member.dashboard_access? ? "#{question} Son accès au tableau de bord sera aussi retiré." : question
  end
end
