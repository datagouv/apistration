namespace :daily_caps do
  desc 'List the daily caps an habilitation went over on DAY (YYYY-MM-DD, default today, Paris time): calls that would have been refused, blank when its counter expired'
  task :report, [:day] => :environment do |_task, args|
    day = args[:day].present? ? Date.iso8601(args[:day]) : DailyCapCounter.today

    csv = Rails.logger.silence { DailyCapReport.new(day).to_csv }

    puts csv
  end
end
