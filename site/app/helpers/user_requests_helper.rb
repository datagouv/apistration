module UserRequestsHelper
  USER_REQUEST_BADGE_MODIFIERS = { 'pending' => 'info', 'accepted' => 'success', 'refused' => 'error' }.freeze

  def user_request_badge_modifier(user_request)
    USER_REQUEST_BADGE_MODIFIERS.fetch(user_request.status)
  end

  def user_request_target_link(user_request)
    target = user_request.target

    case user_request.target_type
    when 'Editor'
      link_to t('user_requests.targets.editor', name: target.name), admin_editor_path(target, onglet: 'security'), class: 'fr-link'
    when 'AuthorizationRequest'
      link_to t('user_requests.targets.authorization_request', external_id: target.external_id, name: target.intitule), admin_authorization_request_path(target, onglet: 'securite'), class: 'fr-link'
    end
  end

  def user_request_ip_list(ips, marked:, mark:, modifier:)
    return tag.p(t('user_requests.no_ip'), class: 'fr-mb-0') if ips.empty?

    badge = tag.span(mark, class: "fr-badge fr-badge--sm fr-badge--no-icon fr-badge--#{modifier}")
    items = ips.map { |ip| user_request_ip_item(ip, badge: (badge if marked.include?(ip))) }

    tag.ul(safe_join(items), class: 'fr-raw-list')
  end

  private

  def user_request_ip_item(address, badge:)
    tag.li(safe_join([tag.code(address), badge].compact, ' '))
  end
end
