class ApplicationController < ActionController::API
  include ErrorHandling
  include Authentication

  # Rails would silently wrap a flat JSON body ({ "name": ... }) into
  # { "user": { "name": ... } }. Turning that off makes the documented body
  # shape required: a missing "user" (or "post", ...) object returns 400.
  wrap_parameters false
end
