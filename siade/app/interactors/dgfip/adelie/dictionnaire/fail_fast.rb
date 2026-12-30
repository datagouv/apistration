module DGFIP::ADELIE::Dictionnaire::FailFast
  protected

  def extra_http_start_options
    {
      open_timeout: 3,
      read_timeout: 3,
      max_retries: 0
    }
  end
end
