# Authentication: "who are you?"
#
# Every action requires a valid "Authorization: Bearer <JWT>" header,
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

  # The signed-in user (Pundit also reads this method).
  attr_reader :current_user

  def require_authentication
    @current_user = authenticate_with_http_token { |token, _options| user_from_token(token) }
    return if @current_user

    render_error(:unauthorized, "You must be signed in: send a valid token as 'Authorization: Bearer <token>'")
  end

  # The user whose id is inside a valid token. nil when the token is invalid
  # or expired, or the user was deleted after the token was made.
  def user_from_token(token)
    payload = JsonWebToken.decode(token)
    User.find_by(id: payload["user_id"]) if payload
  end
end
