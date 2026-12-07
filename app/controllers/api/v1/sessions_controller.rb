class Api::V1::SessionsController < ApplicationController
  allow_unauthenticated_access only: :create
  # Signing in and out is authentication, not authorization: there is no
  # policy to ask.
  skip_pundit_authorization

  # POST /api/v1/session — sign in
  def create
    # authenticate_by takes the same time whether or not the email exists,
    # so response times do not reveal which emails are registered.
    user = User.authenticate_by(email: params[:email].to_s, password: params[:password].to_s)
    return render_error(:unauthorized, "Invalid email or password") unless user

    # The user goes through UserSerializer; the token and its expiry go in "meta".
    meta = { token: JsonWebToken.encode(user), expires_in: JsonWebToken::LIFETIME.to_i }
    render json: UserSerializer.new(user, meta: meta).serializable_hash, status: :created
  end

  # DELETE /api/v1/session — sign out
  #
  # A JWT is not stored on the server, so there is nothing to delete here:
  # the client signs out by throwing its token away. The token itself keeps
  # working until it expires (see JsonWebToken::LIFETIME).
  def destroy
    head :no_content
  end
end
