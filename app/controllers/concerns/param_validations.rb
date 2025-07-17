class ParamValidations
  attr_reader :validateable_params, :params

  def initialize(validateable_params, params)
    @validateable_params = validateable_params
    @params = params
  end

  def call
    validateable_params.map do |vp|
      field = params[vp.field]&.to_s
      regex_match = vp.regex.match? field
      { vp.field =>
        regex_match ||
          (field.nil? && !vp.required) }
    end.reduce(:merge)
  end
end
