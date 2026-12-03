class Api::V1::UsersController < ApplicationController
  allow_unauthenticated_access only: :create
  # Anyone may sign up, so there is no policy to ask.
  skip_pundit_authorization only: :create

  # POST /api/v1/users — sign up
  def create
    user = User.new(user_params)

    if user.save
      render json: UserSerializer.new(user).serializable_hash, status: :created
    else
      render_validation_errors(user)
    end
  end

  private

  # Strong params: only these fields can be set by the client.
  def user_params
    params.expect(user: [ :name, :email, :password ])
  end
end
