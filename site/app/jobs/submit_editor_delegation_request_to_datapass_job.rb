class SubmitEditorDelegationRequestToDatapassJob < ApplicationJob
  UNREACHABLE_DATAPASS_REASON = 'DataPass n’a pas pu recevoir la demande, soumettez-la à nouveau'.freeze

  self.enqueue_after_transaction_commit = Rails.env.development?

  after_discard do |job|
    EditorDelegationRequest.find(job.arguments.first).refused_by_datapass!(UNREACHABLE_DATAPASS_REASON)
  end

  def perform(editor_delegation_request_id, consents)
    request = EditorDelegationRequest.find(editor_delegation_request_id)
    return unless request.submitted?

    EditorDelegationRequest::DatapassSubmission.new(request, signatory: request.submitted_by_user, consents: consents.symbolize_keys).call
  rescue DatapassAPIClient::UnprocessableEntity => e
    refuse(request, e)
  end

  private

  def refuse(request, error)
    request.refused_by_datapass!(error.errors.filter_map { |detail| detail['detail'] }.uniq.to_sentence.presence || error.message)
    MonitoringService.instance.track('DataPass refused an editor delegation request', level: :warning, context: { editor_delegation_request_id: request.id })
  end
end
