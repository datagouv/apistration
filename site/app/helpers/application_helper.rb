require 'kramdown'
require 'kramdown-parser-gfm'

module ApplicationHelper
  def auto_link(text, options = {}, &)
    Anchored::Linker.auto_link(text, options, &)
  end

  def status_to_color(status)
    case status
    when :up
      'success'
    when :has_issues
      'error'
    when :maintenance
      'info'
    else
      'undefined'
    end
  end

  def requested_turbo_frame_id(default, *other_known_ids)
    [default, *other_known_ids].find { |id| id == turbo_frame_request_id } || default
  end

  def main_site?
    request.subdomain.split('.')[0] != 'dashboard'
  end

  def markdown_to_html(content, hard_wrap: true)
    return unless content

    content_tag(:div, class: %(markdown-wrapper)) do
      MarkdownInterpolator.new(content, hard_wrap: hard_wrap).perform.html_safe
    end
  end

  def boolean_i18n(value)
    i18n_key = value ? 'yes' : 'no'
    I18n.t(i18n_key)
  end

  def external_link_to(name = nil, href = nil, html_options = {}, &)
    if block_given?
      html_options = href if href.is_a?(Hash)
      href = name
    end

    html_options = html_options.merge(target: '_blank', rel: 'noopener noreferrer')
    sr_label = content_tag(:span, '(nouvelle fenêtre)', class: 'fr-sr-only')

    if block_given?
      link_to(href, html_options) do
        concat(capture(&))
        concat(sr_label)
      end
    else
      link_to(safe_join([name, sr_label]), href, html_options)
    end
  end

  def full_page_title
    namespace = controller_path.split('/').first
    site_name = t("layouts.#{namespace}.application.title")
    title = content_for?(:page_title) ? content_for(:page_title) : static_page_title
    title.present? ? safe_join([title, site_name], ' — ') : site_name
  end

  def icon(kind)
    "<span class=\"icon #{kind}\" aria-hidden=\"true\"></span>".html_safe
  end

  def api_name
    t("#{namespace}.name")
  end

  def support_email
    t("#{namespace}.support_email")
  end

  private

  def static_page_title
    key = "#{controller_path.tr('/', '.')}.#{action_name}.page_title"
    return t(key).presence if I18n.exists?(key)

    raise "Missing page title for '#{key}'. Use content_for(:page_title) or add the i18n key." if Rails.env.local?
  end
end
