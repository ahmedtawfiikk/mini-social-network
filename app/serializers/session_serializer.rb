# A new sign-in. The token is only known right after the session is created,
# so this serializer is used only in the sign-in response.
class SessionSerializer
  include JSONAPI::Serializer

  attributes :token, :created_at

  belongs_to :user, serializer: UserSerializer
end
