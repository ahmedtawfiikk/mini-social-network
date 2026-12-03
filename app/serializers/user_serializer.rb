# Basic user data. Lists exactly the fields that may leave the API:
# password_digest and the other columns are never exposed.
class UserSerializer
  include JSONAPI::Serializer

  attributes :name, :email, :created_at
end
