# A request from one user (sender) to another (receiver). It stays pending
# until the receiver accepts or rejects it. Accepted and rejected requests are
# kept as history.
#
# The sending rules are validations below, and are also enforced by database
# constraints (see the migration). Who may accept or reject (only the
# receiver) is decided by FriendRequestPolicy.
class FriendRequest < ApplicationRecord
  PENDING_EXISTS = "A pending friend request already exists between you and this user".freeze

  belongs_to :sender, class_name: "User"
  belongs_to :receiver, class_name: "User" # "Receiver must exist" if the id is unknown

  enum :status, { pending: 0, accepted: 1, rejected: 2 }, default: :pending

  # Requests the user sent or received.
  scope :involving, ->(user) { where(sender: user).or(where(receiver: user)) }

  # Requests between two users, whichever of them sent it.
  scope :between, ->(user, other) { where(sender: user, receiver: other).or(where(sender: other, receiver: user)) }

  # Sending rules, checked only when a new request is created.
  validate :not_to_yourself, :not_already_friends, :no_pending_request, on: :create

  # Accepts the request and makes the two users friends.
  # with_lock = one transaction + a lock on this row: the status change and
  # both friendship rows are saved together or not at all, and two accept
  # clicks at the same moment cannot both succeed.
  # Returns false if the request is no longer pending.
  def accept!
    with_lock do
      next false unless pending?

      accepted!
      Friendship.create!(user: sender, friend: receiver)
      Friendship.create!(user: receiver, friend: sender)
      true
    end
  end

  # Rejects the request. It is kept (status "rejected"), and the sender may
  # send a new one later. Returns false if the request is no longer pending.
  def reject!
    with_lock do
      next false unless pending?

      rejected!
      true
    end
  end

  private

  def not_to_yourself
    errors.add(:base, "You can't send a friend request to yourself") if sender_id == receiver_id
  end

  def not_already_friends
    return unless sender && receiver

    errors.add(:base, "You are already friends with this user") if sender.friends_with?(receiver)
  end

  def no_pending_request
    return unless sender && receiver

    errors.add(:base, PENDING_EXISTS) if FriendRequest.pending.between(sender, receiver).exists?
  end
end
