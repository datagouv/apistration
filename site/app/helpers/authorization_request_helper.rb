module AuthorizationRequestHelper
  RAW_STATUS_BADGE_MODIFIERS = {
    'validated' => 'success',
    'refused' => 'error',
    'changes_requested' => 'warning',
    'revoked' => 'purple-glycine'
  }.freeze

  def simple_view_offers_action?(active_tokens)
    FeatureFlags.token_reveal? || active_tokens.any? { |token| token.card_status == 'expiring_soon' }
  end

  def token_reveal_notice?(authorization_request, active_tokens)
    return false if FeatureFlags.token_reveal? || authorization_request.suspended?

    active_tokens.any? || authorization_request.eligible_for_token_creation?
  end

  def authorization_request_status_badge(authorization_request)
    tag.p(class: "fr-badge fr-mb-1v fr-badge--sm fr-badge--#{authorization_request_status_color(authorization_request)}") do
      safe_join([tag.span(authorization_request_status_icon(authorization_request), aria: { hidden: true }), ' ', authorization_request_status_label(authorization_request)])
    end
  end

  def authorization_request_raw_status_badge(authorization_request)
    badges = [tag.p(authorization_request.status.presence || 'sans statut', class: ['fr-badge fr-badge--sm fr-badge--no-icon fr-mb-1v', raw_status_badge_color_class(authorization_request)])]
    badges << tag.p('suspendue', class: 'fr-badge fr-badge--sm fr-badge--warning fr-mb-1v') if authorization_request.suspended?

    safe_join(badges, ' ')
  end

  def token_creation_closed_message(authorization_request)
    t("shared.authorization_requests.token_manager.creation_closed.#{authorization_request.displayed_status}", default: t('shared.authorization_requests.token_manager.creation_closed.default'))
  end

  def suspension_support_link(authorization_request)
    mail_to support_email, support_email, subject: t('shared.authorization_requests.suspension_notice.support_subject', external_id: authorization_request.external_id)
  end

  def allowed_ip_ranges_support_link(authorization_request)
    mail_to support_email, support_email, subject: I18n.t('shared.authorization_requests.allowed_ip_ranges.support_subject', external_id: authorization_request.external_id)
  end

  private

  def raw_status_badge_color_class(authorization_request)
    modifier = RAW_STATUS_BADGE_MODIFIERS[authorization_request.status]

    "fr-badge--#{modifier}" if modifier
  end

  def authorization_request_status_color(authorization_request)
    I18n.t("shared.authorization_requests.status.color.#{authorization_request.displayed_status}")
  end

  def authorization_request_status_icon(authorization_request)
    I18n.t("shared.authorization_requests.status.icon.#{authorization_request.displayed_status}")
  end

  def authorization_request_status_label(authorization_request)
    I18n.t("shared.authorization_requests.status.label.#{authorization_request.displayed_status}")
  end
end
