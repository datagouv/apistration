class DGFIP::ADELIE::Dictionnaire::Authenticate < DGFIP::ADELIE::Authenticate
  include DGFIP::ADELIE::Dictionnaire::FailFast

  protected

  def cache_key
    DGFIP::ADELIE::Authenticate.name.underscore.to_sym
  end
end
