module AdminAuthorizationRequestsHelper
  ROLE_LABELS = {
    'demandeur' => 'Demandeur',
    'contact_metier' => 'Contact métier',
    'contact_technique' => 'Contact technique'
  }.freeze

  def admin_authorization_request_role_label(role)
    ROLE_LABELS.fetch(role, role)
  end
end
