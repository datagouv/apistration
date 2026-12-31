FactoryBot.define do
  factory :ignored_security_problem do
    authorization_request
    admin factory: %i[user admin]
    problem { 'no_ip_list' }
    reason { 'Vu avec le client' }
    expires_at { 3.months.from_now }
  end
end
