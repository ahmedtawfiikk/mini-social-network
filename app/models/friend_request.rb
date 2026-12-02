# A request from one user (sender) to another (receiver). Accepted and
# rejected requests are kept as history.
class FriendRequest < ApplicationRecord
  belongs_to :sender, class_name: "User"
  belongs_to :receiver, class_name: "User"

  enum :status, { pending: 0, accepted: 1, rejected: 2 }, default: :pending
end
