class TurboStreamExamplesController < ApplicationController
  # Practice pages, so no login is needed.
  allow_unauthenticated_access

  # GET /turbo_stream_examples
  def index
    @messages = messages
    @count = @messages.size
  end

  # POST /turbo_stream_examples
  #
  # A normal Turbo form sends the request with an Accept header that includes
  # text/vnd.turbo-stream.html. Rails then picks format.turbo_stream and the
  # response is a set of <turbo-stream> actions, not a whole page.
  #
  # The opt-out form (data-turbo="false") sends a normal browser request, so
  # Rails picks format.html and redirects. That causes a full page reload.
  def create
    @message = {
      "id" => SecureRandom.uuid,
      "body" => params[:message].to_s.first(120).presence || "(blank message)",
      "created_at" => Time.current.strftime("%H:%M:%S")
    }

    session[:turbo_stream_messages] = messages + [ @message ]
    @count = session[:turbo_stream_messages].size

    respond_to do |format|
      format.turbo_stream do
        render turbo_stream: [
          # The list is no longer empty.
          turbo_stream.remove("empty_note"),

          # Add one new message to the end of the list.
          turbo_stream.append(
            "messages",
            partial: "turbo_stream_examples/message",
            locals: { message: @message }
          ),

          # Replace the element that shows the count.
          turbo_stream.replace(
            "message_count",
            partial: "turbo_stream_examples/count",
            locals: { count: @count }
          ),

          # Replace the panel that shows the request details.
          turbo_stream.replace(
            "last_request",
            partial: "turbo_stream_examples/last_request"
          )
        ]
      end

      format.html do
        redirect_to turbo_stream_examples_path,
          notice: "Message added with a full page reload (no Turbo Stream)."
      end
    end
  end

  # DELETE /turbo_stream_examples/:id
  def destroy
    @message_id = params[:id].to_s
    session[:turbo_stream_messages] = messages.reject { |message| message["id"] == @message_id }
    @count = session[:turbo_stream_messages].size

    respond_to do |format|
      format.turbo_stream do
        streams = [
          turbo_stream.remove("message_#{@message_id}"),
          turbo_stream.replace(
            "message_count",
            partial: "turbo_stream_examples/count",
            locals: { count: @count }
          ),
          turbo_stream.replace(
            "last_request",
            partial: "turbo_stream_examples/last_request"
          )
        ]

        if @count.zero?
          streams << turbo_stream.append(
            "messages",
            partial: "turbo_stream_examples/empty_note"
          )
        end

        render turbo_stream: streams
      end

      format.html { redirect_to turbo_stream_examples_path }
    end
  end

  # DELETE /turbo_stream_examples
  #
  # Demonstrates turbo_stream.update, which replaces the INNER HTML of a
  # target instead of the target element itself.
  def reset
    session[:turbo_stream_messages] = []

    respond_to do |format|
      format.turbo_stream do
        render turbo_stream: [
          turbo_stream.update("messages", ""),
          turbo_stream.append(
            "messages",
            partial: "turbo_stream_examples/empty_note"
          ),
          turbo_stream.replace(
            "message_count",
            partial: "turbo_stream_examples/count",
            locals: { count: 0 }
          ),
          turbo_stream.replace(
            "last_request",
            partial: "turbo_stream_examples/last_request"
          )
        ]
      end

      format.html { redirect_to turbo_stream_examples_path }
    end
  end

  private

  # Small in-session store for the practice page. A real app would use a model
  # and a database; this keeps the demo focused on Turbo Streams.
  def messages
    session[:turbo_stream_messages] || []
  end
end
