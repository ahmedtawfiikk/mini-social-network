class FriendRequestSerializer
  include JSONAPI::Serializer

  attributes :status, :created_at, :updated_at

  belongs_to :sender, serializer: UserSerializer
  belongs_to :receiver, serializer: UserSerializer
end
