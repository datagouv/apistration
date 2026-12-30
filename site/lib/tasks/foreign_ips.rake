namespace :foreign_ips do
  desc 'Let habilitations call from outside France: rake "foreign_ips:allow[admin email,48824 55350]"'
  task :allow, %i[admin_email datapass_ids] => :environment do |_, args|
    admin = User.find_by!(email: args.fetch(:admin_email))
    raise 'This user is not an admin' unless admin.admin?

    allowance = ForeignIpsAllowance.new(admin:)

    args.fetch(:datapass_ids).split.uniq.each do |datapass_id|
      puts "#{datapass_id}: #{allowance.allow(datapass_id)}"
    end
  end
end
