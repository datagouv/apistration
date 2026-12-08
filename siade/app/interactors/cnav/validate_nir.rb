class CNAV::ValidateNIR < ValidateParamInteractor
  NIR_WITHOUT_KEY_FORMAT = /\A[1-478]\d{4}(?:\d{2}|2[AB])\d{6}\z/i

  raises UnprocessableEntityError, field: :nir

  def call
    invalid_param!(:nir) unless String.try_convert(param(:nir))&.match?(NIR_WITHOUT_KEY_FORMAT)
  end
end
