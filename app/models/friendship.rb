# One direction of a friendship: user -> friend. Every friendship is stored
# as two rows, (A, B) and (B, A), created together by FriendRequest#accept!.
class Friendship < ApplicationRecord
  belongs_to :user
  belongs_to :friend, class_name: "User"
end
