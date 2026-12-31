class SecurityReview::FollowUp < SecurityReview::Problem
  def pending?
    authorization_request.needs_follow_up?
  end

  def ignorable?
    false
  end

  def note
    authorization_request.follow_up_note
  end
end
