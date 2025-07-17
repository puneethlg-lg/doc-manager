module ValidateableParams
  extend ActiveSupport::Concern

  included do
    define_method(:param_validations) do
      @param_validations ||= ParamValidations.new(self.class.validateables,
                                                  params).call
    end

    define_method(:param_validation_errors?) do
      !param_validations.values.all?
    end

    define_method(:validate_params!) do
      return unless param_validation_errors?

      errored = param_validations.reject { |_field, val| val }

      error = "Invalid parameters: #{errored.keys.map(&:to_s).map(&:capitalize)}"
      flash[:error] = error
      respond_to do |format|
        format.html do
          render params["action"].to_sym,
                 status: :unprocessable_entity
        end
      end
    end
  end

  class_methods do
    attr_accessor :validateables

    def validateable_param(field:, regex:, required:)
      self.validateables ||= []
      param = ValidateableParam.new(field, regex, required)
      self.validateables.push(param)
    end
  end
end
