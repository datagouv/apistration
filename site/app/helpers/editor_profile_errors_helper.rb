module EditorProfileErrorsHelper
  def editor_profile_errors(form, attribute, classes: nil)
    errors = form.object.errors[attribute]
    return if errors.empty?

    content_tag(:div, class: ['fr-messages-group', classes], id: editor_profile_error_id(form, attribute)) do
      safe_join(errors.map { |message| content_tag(:p, message, class: 'fr-error-text') })
    end
  end

  def editor_profile_error_id(form, attribute)
    form.field_id(attribute, :error)
  end

  def editor_profile_error_aria(form, attribute)
    form.object.errors[attribute].any? ? { invalid: true, describedby: editor_profile_error_id(form, attribute) } : {}
  end
end
