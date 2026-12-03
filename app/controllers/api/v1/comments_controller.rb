class Api::V1::CommentsController < ApplicationController
  # POST /api/v1/posts/:post_id/comments — comment on a post
  def create
    post = Post.find(params[:post_id]) # 404 if the post does not exist

    # Ask the policy before reading the body: someone who may not comment
    # gets 403, whatever they sent.
    comment = post.comments.build(user: current_user)
    authorize comment
    comment.assign_attributes(comment_params)

    if comment.save
      render json: CommentSerializer.new(comment, include: [ :user ]).serializable_hash, status: :created
    else
      render_validation_errors(comment)
    end
  end

  private

  def comment_params
    params.expect(comment: [ :body ])
  end
end
