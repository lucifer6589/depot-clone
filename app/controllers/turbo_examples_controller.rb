class TurboExamplesController < ApplicationController
  # Practice pages, so no login is needed.
  allow_unauthenticated_access

  # GET /turbo_examples
  def index
    @server_time = Time.current
    @submissions = session[:turbo_examples_submissions].to_i
  end

  # GET /turbo_examples/second
  def second
    @server_time = Time.current
  end

  # POST /turbo_examples
  def create
    session[:turbo_examples_submissions] = session[:turbo_examples_submissions].to_i + 1
    message = params[:message].presence || "(no message text)"

    redirect_to turbo_examples_path,
      notice: "Form submitted: #{message}. The redirect was followed by Turbo Drive."
  end
end
