module SecurityReviewsHelper
  def security_review_filters
    params.permit(:search, :problem, :tri, :page).to_h.compact_blank.symbolize_keys
  end

  def security_review_title(authorization_request)
    authorization_request.intitule.presence || 'Sans intitulé'
  end

  def security_problem_text(key, text, **)
    t("admin.security_reviews.problems.#{key}.#{text}", **)
  end

  def security_tokens_text(problem, count, **)
    total = problem.tokens_count
    text = count == total ? :all_tokens : :several_tokens

    security_problem_text(problem.key, total == 1 ? :only_token : text, count:, total:, **)
  end

  def security_calls_count(count)
    t('admin.security_reviews.calls', count:, number: number_with_delimiter(count))
  end

  def security_share(share)
    return t('admin.security_reviews.tiny_share') if share < 0.001

    number_to_percentage(share * 100, precision: 1, strip_insignificant_zeros: true, format: '%n %')
  end

  def wide_range_settings_path(problem)
    editor = problem.wide_ips.first.editor
    return admin_editor_path(editor, onglet: 'security') if editor

    admin_authorization_request_path(problem.authorization_request, onglet: 'securite', anchor: 'ip-autorisees')
  end

  def wide_range_finding(allowed_ip)
    return :editor_finding if allowed_ip.editor

    allowed_ip.token ? :token_finding : :finding
  end
end
