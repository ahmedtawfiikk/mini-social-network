# Builds the JSON body of every error response, in the JSON:API error format:
#
#   { "errors": [ { "status": "422", "title": "Unprocessable Content",
#                   "detail": "Email has already been taken",
#                   "source": { "pointer": "/data/attributes/email" } } ] }
#
# jsonapi-serializer only serializes records, so errors get this small
# serializer of their own. Every endpoint uses it (see ErrorHandling).
class ErrorSerializer
  # One error with a plain message:
  #   ErrorSerializer.from_message(:unauthorized, "Invalid email or password")
  def self.from_message(status, detail)
    new(status, [ { detail: detail } ])
  end

  # One error per validation problem on a model, each pointing at its field.
  def self.from_model(record, status: :unprocessable_content)
    errors = record.errors.map do |error|
      entry = { detail: error.full_message }
      entry[:source] = { pointer: "/data/attributes/#{error.attribute}" } unless error.attribute == :base
      entry
    end

    new(status, errors)
  end

  def initialize(status, errors)
    @status = status
    @errors = errors
  end

  def serializable_hash
    code = Rack::Utils.status_code(@status)
    title = Rack::Utils::HTTP_STATUS_CODES[code]

    { errors: @errors.map { |error| { status: code.to_s, title: title, **error } } }
  end
end
