module DGFIP::ADELIE::Dictionnaire::FailFast
  protected

  def extra_http_start_options
    {
      open_timeout: 2,
      read_timeout: 2,
      max_retries: 0
    }
  end
end
