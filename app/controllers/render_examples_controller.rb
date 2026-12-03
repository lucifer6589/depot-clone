# Practice pages for the "Using render" section of the
# "Layouts and Rendering in Rails" guide:
# https://guides.rubyonrails.org/layouts_and_rendering.html#using-render
#
# Each action shows ONE way to build a response. Open the URLs listed in
# app/views/render_examples/index.html.erb and compare what the browser gets.
class RenderExamplesController < ApplicationController
  # These are practice pages, so we do not need to log in first.
  allow_unauthenticated_access

  # 1. Rendering by default (convention over configuration)
  #
  # We do NOT call render here. Rails sees that the action is named
  # `automatic_render`, so it automatically renders:
  #   app/views/render_examples/automatic_render.html.erb
  def automatic_render
    @message = "Rails picked this template for us. No render call was needed."
  end

  # 2. Rendering another action's template
  #
  # `render :automatic_render` uses the template above, but the URL stays on
  # /render_examples/render_other_template. The code in `automatic_render`
  # does NOT run, so we set @message ourselves.
  def render_other_template
    @message = "This is the automatic_render template, reused by another action."
    render :automatic_render
  end

  # 3. Rendering a template from another controller
  #
  # A slash in the name means "look in app/views/books/". Again, only the
  # TEMPLATE is rendered; BooksController#index does not run. That is why we
  # load @books here ourselves.
  def render_other_controller
    @books = Book.where.not(supplier_id: nil).order(:title).limit(3)
    render "books/index"
  end

  # 4. Rendering plain text
  #
  # `plain:` sends text with no HTML layout around it. View source in the
  # browser and you will see only this sentence.
  def plain
    render plain: "OK - this is plain text, not an HTML page."
  end

  # 5. Rendering a small piece of HTML
  #
  # `html:` is handy for a short snippet. Notice that it does NOT wrap the
  # snippet in the application layout; the response is only the <strong> tag.
  def html
    render html: helpers.tag.strong("Hello from render html")
  end

  # 6. Rendering JSON
  #
  # Rails converts the hash to JSON and sets the content type to
  # application/json. You do not need to call to_json yourself.
  def json
    render json: {
      message: "Hello from render json",
      book_count: Book.count
    }
  end

  # 7. Changing the HTTP status code
  #
  # The body is normal text, but the response status is 404 (Not Found).
  # Open the browser's Network tab to see it.
  def status
    render plain: "This page is deliberately returning HTTP 404.", status: :not_found
  end

  # 8. Rendering without the layout
  #
  # `layout: false` skips app/views/layouts/application.html.erb, so you get
  # only the template's own HTML: no header, sidebar, or footer.
  def no_layout
    @message = "This template is rendered without the application layout."
    render :automatic_render, layout: false
  end

  # 9. render vs redirect_to
  #
  # `render` builds THIS response. `redirect_to` tells the browser to make a
  # NEW request to another URL. Watch the URL change in the address bar.
  def redirect_example
    redirect_to render_examples_path, notice: "redirect_to sent the browser to a new URL."
  end
end
