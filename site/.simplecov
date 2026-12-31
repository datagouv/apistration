require 'simplecov-console'

SimpleCov.profiles.define 'site' do
  load_profile 'rails'

  add_filter 'app/jobs/application_job.rb'
  add_filter 'app/mailers/application_mailer.rb'
  add_filter 'lib/tasks/'
  add_filter 'lib/mailer_previews/'

  SimpleCov.formatter = SimpleCov::Formatter::MultiFormatter.new(
    [
      SimpleCov::Formatter::HTMLFormatter,
      SimpleCov::Formatter::Console
    ]
  )
end
