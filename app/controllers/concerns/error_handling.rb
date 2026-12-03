# Turns the common failures into error responses in one place, so every
# endpoint answers the same way (see ErrorSerializer for the JSON shape).
module ErrorHandling
  extend ActiveSupport::Concern

  included do
    # 404: Model.find(id) found nothing.
    rescue_from ActiveRecord::RecordNotFound do
      render_error(:not_found, "Not found")
    end

    # 403: signed in, but a Pundit policy said no.
    rescue_from Pundit::NotAuthorizedError do |error|
      render_error(:forbidden, forbidden_message(error))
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

  # A clear message per policy rule, from config/locales/en.yml, e.g.
  #   pundit.comment_policy.create?  =>  "You can only comment on ..."
  # Falls back to pundit.default when a rule has no message of its own.
  def forbidden_message(error)
    policy_name = error.policy.class.to_s.underscore
    I18n.t("pundit.#{policy_name}.#{error.query}", default: :"pundit.default")
  end
end
