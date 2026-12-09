class Admin::Tokens::CaptureCreationAttributes < ApplicationInteractor
  def call
    context.admin_after_attributes = {
      'exp' => context.token.exp,
      'scopes' => context.token.scopes,
      'allowed_ips' => context.token.allowed_ips_as_strings
    }
  end
end
