class SecurityReview::NoIpList < SecurityReview::Problem
  def raised?
    unlisted_callers.any?
  end

  def facts
    unlisted_callers.map { |unlisted| unlisted.token.id }.sort
  end

  def unlisted_tokens_count
    unlisted_callers.count { |unlisted| unlisted.editor.nil? }
  end

  def tokens_count
    subject.own_callers.size
  end

  def unlisted_tokens_text
    return :only_token if tokens_count == 1

    unlisted_tokens_count == tokens_count ? :all_tokens : :several_tokens
  end

  def editors
    unlisted_callers.filter_map(&:editor).uniq
  end

  private

  def unlisted_callers
    @unlisted_callers ||= subject.callers.reject(&:ip_filtered?)
  end
end
