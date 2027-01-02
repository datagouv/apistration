FactoryBot.define do
  factory :allowed_ips_change_request, class: 'UserRequest::AllowedIpsChange' do
    transient do
      allowed_ips { ['203.0.113.10'] }
    end

    target factory: :editor
    requester { association(:user, editor: target) }
    api { 'entreprise' }
    add_attribute(:before) { { 'allowed_ips' => UserRequest::AllowedIpsChange.new(target:).current_ips } }
    allowed_ips_text { allowed_ips.join("\n") }

    trait :on_authorization_request do
      target factory: %i[authorization_request validated]
      requester { create(:user_authorization_request_role, authorization_request: target, role: 'contact_technique').user }
    end
  end
end
