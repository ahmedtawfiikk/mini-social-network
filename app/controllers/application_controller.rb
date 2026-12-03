class ApplicationController < ActionController::API
  include ErrorHandling
  include Authentication # who are you?
  include Pundit::Authorization # may you do this? (policies in app/policies)

  # Rails would silently wrap a flat JSON body ({ "name": ... }) into
  # { "user": { "name": ... } }. Turning that off makes the documented body
  # shape required: a missing "user" (or "post", ...) object returns 400.
  wrap_parameters false

  # Safety net: every action must ask a Pundit policy, either with
  # `authorize record` or, for lists, with `policy_scope(Model)`.
  # An action that forgets raises an error instead of quietly letting the
  # request through. Sign up, sign in and sign out opt out explicitly.
  after_action :verify_pundit_authorization

  def self.skip_pundit_authorization(**options)
    skip_after_action :verify_pundit_authorization, **options
  end

  private

  def verify_pundit_authorization
    return if pundit_policy_authorized? || pundit_policy_scoped?

    raise Pundit::AuthorizationNotPerformedError, self.class
  end
end
