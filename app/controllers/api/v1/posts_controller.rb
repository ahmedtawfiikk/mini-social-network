class Api::V1::PostsController < ApplicationController
  # POST /api/v1/posts — create a post
  def create
    # The author is always the signed-in user; a user_id in the body is ignored.
    post = current_user.posts.build
    authorize post
    post.assign_attributes(post_params)

    if post.save
      render json: PostSerializer.new(post, include: [ :user ]).serializable_hash, status: :created
    else
      render_validation_errors(post)
    end
  end

  private

  def post_params
    params.expect(post: [ :body ])
  end
end
