module RedocHelper
  def redoc_spec_path
    case action_name
    when 'redoc_editor' then editor_openapi_definition_path
    when 'redoc_v2' then api_particulier_openapi_v2_definition_path
    when 'redoc_v3' then api_particulier_openapi_v3_definition_path
    when 'redoc'
      namespace == 'api_particulier' ? openapi_definition_path : openapi_without_deprecated_definition_path
    end
  end
end
