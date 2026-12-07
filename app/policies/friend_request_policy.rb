# Who may do what with friend requests.
class FriendRequestPolicy < ApplicationPolicy
  # Any signed-in user may send a request. Whether this particular request is
  # allowed (not to yourself, not to a friend, not twice) is checked by the
  # validations in FriendRequest, which answer with 422.
  def create? = true

  # Only the receiver can accept or reject a request.
  def accept? = receiver?
  def reject? = receiver?

  # A user only ever sees requests they sent or received. Anyone else asking
  # for a request gets 404, so they don't even learn that it exists.
  class Scope < ApplicationPolicy::Scope
    def resolve = scope.involving(user)
  end

  private

  def receiver? = record.receiver_id == user.id
end
