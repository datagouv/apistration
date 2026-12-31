module UserRequestsHelper
  USER_REQUEST_BADGE_MODIFIERS = { 'pending' => 'info', 'accepted' => 'success', 'refused' => 'error' }.freeze

  def user_request_badge_modifier(user_request)
    USER_REQUEST_BADGE_MODIFIERS.fetch(user_request.status)
  end

  def user_request_target_name(user_request)
    target = user_request.target

    case user_request.target_type
    when 'Editor'
      t('user_requests.targets.editor', name: target.name)
    when 'AuthorizationRequest'
      t('user_requests.targets.authorization_request', external_id: target.external_id, name: target.intitule.presence || t('user_requests.untitled'))
    end
  end

  def user_request_target_link(user_request)
    path = case user_request.target_type
           when 'Editor' then admin_editor_path(user_request.target, onglet: 'security')
           when 'AuthorizationRequest' then admin_authorization_request_path(user_request.target, onglet: 'securite')
           end

    link_to user_request_target_name(user_request), path, class: 'fr-link'
  end

  def user_request_ip_list(ips, marked: [], badge: nil)
    return tag.p(t('user_requests.no_ip'), class: 'fr-mb-0') if ips.empty?

    tag.ul(safe_join(ips.map { |ip| user_request_ip_item(ip, badge: (badge if marked.include?(ip))) }), class: 'fr-raw-list')
  end

  def user_request_mark(label, modifier)
    tag.span(label, class: "fr-badge fr-badge--sm fr-badge--no-icon fr-badge--#{modifier}")
  end

  private

  def user_request_ip_item(address, badge:)
    tag.li(safe_join([tag.code(address), badge].compact, ' '))
  end
end
