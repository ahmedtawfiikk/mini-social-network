class PostSerializer
  include JSONAPI::Serializer

  attributes :body, :created_at, :updated_at

  belongs_to :user, serializer: UserSerializer # the author
end
