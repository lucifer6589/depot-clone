class TurboFrameExamplesController < ApplicationController
  # Practice pages, so no login is needed.
  allow_unauthenticated_access

  # GET /turbo_frame_examples
  def index
    load_page(1)
  end

  # GET /turbo_frame_examples/plain?step=2
  #
  # A normal link points here. Turbo Drive fetches the whole page and swaps the
  # whole <body>, so every marker on the page changes.
  def plain
    load_page(params[:step])
    render :index
  end

  # GET /turbo_frame_examples/frame?step=2
  #
  # A link inside turbo_frame_tag "frame_demo" points here. Turbo sends the
  # "Turbo-Frame: frame_demo" request header, reads the matching frame out of
  # the response, and replaces only that frame in the current page.
  def frame
    load_page(params[:step])

    if turbo_frame_request?
      # A frame request only needs the matching frame.
      render :frame, layout: false
    else
      # Someone opened this URL directly in the browser, so show the full page.
      render :index
    end
  end

  private

  def load_page(step)
    @step = step.to_i
    @step = 1 unless @step == 2

    # These random values let you see which parts of the page were re-rendered.
    @page_marker = SecureRandom.hex(3)
    @plain_marker = SecureRandom.hex(3)
    @frame_marker = SecureRandom.hex(3)
    @rendered_at = Time.current
    @frame_request = request.headers["Turbo-Frame"]
  end
end
