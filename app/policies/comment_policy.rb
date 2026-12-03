# Who may do what with comments. `record` is a comment on a post.
class CommentPolicy < ApplicationPolicy
  # Allowed only on your own posts or a friend's posts.
  def create?
    post_author = record.post.user
    post_author == user || user.friends_with?(post_author)
  end
end
