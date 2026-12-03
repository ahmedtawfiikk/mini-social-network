# Turns the common failures into error responses in one place, so every
# endpoint answers the same way (see ErrorSerializer for the JSON shape).
module ErrorHandling
  extend ActiveSupport::Concern

  included do
    # 404: Model.find(id) found nothing.
    rescue_from ActiveRecord::RecordNotFound do
      render_error(:not_found, "Not found")
    end

    # 400: the expected body key is missing, e.g. no "user" object on sign up.
    rescue_from ActionController::ParameterMissing do |error|
      render_error(:bad_request, error.message)
    end

    # 400: the request body is not valid JSON.
    rescue_from ActionDispatch::Http::Parameters::ParseError do
      render_error(:bad_request, "The request body is not valid JSON")
    end
  end

  private

  # Renders one error with a message.
  def render_error(status, detail)
    render json: ErrorSerializer.from_message(status, detail).serializable_hash, status: status
  end

  # Renders a model's validation errors (422).
  def render_validation_errors(record)
    render json: ErrorSerializer.from_model(record).serializable_hash, status: :unprocessable_content
  end
end
