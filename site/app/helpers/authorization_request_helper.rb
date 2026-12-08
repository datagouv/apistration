module AuthorizationRequestHelper
  def authorization_request_status_badge(authorization_request)
    tag.p(class: "fr-badge fr-mb-1v fr-badge--sm fr-badge--#{authorization_request_status_color(authorization_request)}") do
      safe_join([tag.span(authorization_request_status_icon(authorization_request), aria: { hidden: true }), ' ', authorization_request_status_label(authorization_request)])
    end
  end

  private

  def authorization_request_status_color(authorization_request)
    I18n.t("shared.authorization_requests.status.color.#{authorization_request.status}")
  end

  def authorization_request_status_icon(authorization_request)
    I18n.t("shared.authorization_requests.status.icon.#{authorization_request.status}")
  end

  def authorization_request_status_label(authorization_request)
    I18n.t("shared.authorization_requests.status.label.#{authorization_request.status}")
  end
end
