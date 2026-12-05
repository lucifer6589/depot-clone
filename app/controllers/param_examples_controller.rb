# Practice controller for section 8 of the Action View Form Helpers guide:
# "Form Input Naming Conventions and params Hash"
# https://guides.rubyonrails.org/form_helpers.html#form-input-naming-conventions-and-params-hash
#
# HTML forms only send name/value strings. Rails reads the brackets in the
# `name` attribute and turns those strings into nested arrays and hashes.
class ParamExamplesController < ApplicationController
  allow_unauthenticated_access

  # GET /param_examples
  def index
  end

  # POST /param_examples
  #
  # request.request_parameters gives us only the values that came from the
  # form body (not controller, action, or query-string values).
  def submit
    @example = params[:example]
    @request_params = request.request_parameters.except("example")
    render :index
  end
end
