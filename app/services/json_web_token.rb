# Creates and reads the sign-in tokens (JSON Web Tokens).
#
# A JWT is a signed string with three parts: header.payload.signature.
# The payload holds the user's id and an expiry time. The signature is made
# with a secret only the server knows, so a client cannot change the payload
# (for example, put another user's id in it) without the token being rejected.
# Nothing is stored in the database: the token itself says who you are.
class JsonWebToken
  ALGORITHM = "HS256" # HMAC with SHA-256: one shared secret signs and checks
  LIFETIME = 24.hours # a token stops working 24 hours after sign in

  # Returns a new token for the user.
  def self.encode(user)
    payload = { user_id: user.id, exp: LIFETIME.from_now.to_i }
    JWT.encode(payload, secret, ALGORITHM)
  end

  # Returns the payload ({ "user_id" => 1, "exp" => ... }), or nil when the
  # token is broken, was changed, was signed with another secret, or expired.
  def self.decode(token)
    JWT.decode(token, secret, true, { algorithm: ALGORITHM }).first
  rescue JWT::DecodeError
    nil
  end

  # Rails' own secret: read from the SECRET_KEY_BASE environment variable in
  # production, generated automatically (tmp/local_secret.txt) in development.
  def self.secret
    Rails.application.secret_key_base
  end
end
