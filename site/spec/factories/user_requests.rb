FactoryBot.define do
  factory :allowed_ips_change_request, class: 'UserRequest::AllowedIpsChange' do
    transient do
      allowed_ips { ['203.0.113.10'] }
    end

    requester factory: :user
    target factory: :editor
    api { 'entreprise' }
    add_attribute(:before) { { 'allowed_ips' => UserRequest::AllowedIpsChange.new(target:).current_ips } }
    allowed_ips_text { allowed_ips.join("\n") }
  end
end
