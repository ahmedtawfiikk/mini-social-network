# Who may do what with posts.
class PostPolicy < ApplicationPolicy
  # Any signed-in user may write a post. The author is always the signed-in
  # user (set by the controller, never taken from the request).
  def create? = true
end
