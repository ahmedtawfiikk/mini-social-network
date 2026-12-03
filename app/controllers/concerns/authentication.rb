# Authentication: "who are you?"
#
# Every action requires a valid "Authorization: Bearer <token>" header,
# except the ones a controller opens up with allow_unauthenticated_access
# (sign up and sign in). What a signed-in user may do is decided separately,
# by Pundit policies (authorization).
module Authentication
  extend ActiveSupport::Concern

  included do
    # Rails' parser for "Authorization: Bearer <token>" headers.
    include ActionController::HttpAuthentication::Token::ControllerMethods

    before_action :require_authentication
  end

  class_methods do
    def allow_unauthenticated_access(**options)
      skip_before_action :require_authentication, **options
    end
  end

  private

  # The session whose token came with this request.
  attr_reader :current_session

  # The signed-in user (Pundit also reads this method).
  def current_user
    current_session&.user
  end

  def require_authentication
    @current_session = authenticate_with_http_token { |token, _options| Session.find_by_token(token) }
    return if @current_session

    render_error(:unauthorized, "You must be signed in: send a valid token as 'Authorization: Bearer <token>'")
  end
end
