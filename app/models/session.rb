# A signed-in device. The client proves who it is by sending the session's
# token as "Authorization: Bearer <token>".
#
# Only a SHA-256 digest of the token is stored, so a leaked database does not
# leak usable tokens. SHA-256 (not bcrypt) is enough because the token is long
# and random, and it lets us find the session by its digest directly.
class Session < ApplicationRecord
  belongs_to :user

  # The raw token. It only exists in memory right after creation, so it can be
  # returned to the client once (in the sign-in response).
  attr_reader :token

  before_validation :generate_token, on: :create

  validates :token_digest, presence: true, uniqueness: true

  # Returns the session for a raw token, or nil when the token is unknown
  # (never issued, or its session was deleted by signing out).
  def self.find_by_token(token)
    return if token.blank?

    find_by(token_digest: digest(token))
  end

  def self.digest(token)
    OpenSSL::Digest::SHA256.hexdigest(token)
  end

  private

  def generate_token
    @token = SecureRandom.urlsafe_base64(32) # 256 random bits
    self.token_digest = self.class.digest(@token)
  end
end
