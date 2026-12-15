module DatapassWebhook::SnapshotFreshness
  private

  def stale_snapshot?
    datapass_updated_at.present? &&
      context.authorization_request.datapass_updated_at.present? &&
      datapass_updated_at < context.authorization_request.datapass_updated_at
  end

  def missing_event_facts
    authorization_request_attributes_for_current_event.select { |attribute, _| context.authorization_request.public_send(attribute).nil? }
  end

  def datapass_updated_at
    return if context.updated_at.blank?

    @datapass_updated_at ||= Time.zone.parse(context.updated_at.to_s)
  end
end
