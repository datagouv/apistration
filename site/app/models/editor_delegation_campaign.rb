class EditorDelegationCampaign < ApplicationRecord
  APIS = %w[entreprise particulier].freeze

  belongs_to :editor

  has_many :editor_delegation_requests,
    dependent: :restrict_with_exception

  validates :api, inclusion: { in: APIS }
  validates :datapass_form_uid, presence: true, uniqueness: { scope: :editor_id }

  delegate :name, to: :datapass_formulaire, prefix: true

  def datapass_data
    datapass_formulaire.data.merge(data)
  end

  def datapass_definition
    DatapassDefinition.find(api)
  end

  private

  def datapass_formulaire
    DatapassFormulaire.find(datapass_form_uid, api:)
  end
end
