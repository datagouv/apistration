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

    link_to user_request_target_name(user_request).upcase_first, path, class: 'fr-link'
  end

  def user_request_ip_list(ips)
    return tag.p(t('user_requests.no_ip'), class: 'fr-mb-0') if ips.empty?

    tag.ul(safe_join(ips.map { |ip| tag.li(tag.code(ip)) }), class: 'fr-raw-list')
  end

  def user_request_ip_codes(ips)
    safe_join(ips.map { |ip| tag.code(ip) }, ' ')
  end

  def user_request_ip_change(ips, kind:, sign:, label:)
    return if ips.empty?

    tag.p(class: "ip-changes__group ip-changes__group--#{kind}") do
      safe_join([tag.span(label, class: 'fr-sr-only'), tag.span(sign, 'aria-hidden': true), user_request_ip_codes(ips)], ' ')
    end
  end

  def user_request_warning(text)
    tag.p(class: 'user-request__warning') do
      safe_join([tag.span(class: 'fr-icon-warning-line fr-icon--sm', 'aria-hidden': true), text], ' ')
    end
  end
end
