class ValidateRNA < ValidateParamInteractor
  raises UnprocessableEntityError, field: :rna

  def call
    return if RNAId.new(context.params[:rna]).valid?

    invalid_param!(:rna)
  end
end
