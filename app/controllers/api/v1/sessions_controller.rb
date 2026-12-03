class Api::V1::SessionsController < ApplicationController
  allow_unauthenticated_access only: :create
  # Signing in is authentication, not authorization. Signing out only ever
  # deletes the caller's own session (the one its token belongs to).
  skip_pundit_authorization

  # POST /api/v1/session — sign in
  def create
    # authenticate_by takes the same time whether or not the email exists,
    # so response times do not reveal which emails are registered.
    user = User.authenticate_by(email: params[:email].to_s, password: params[:password].to_s)
    return render_error(:unauthorized, "Invalid email or password") unless user

    new_session = user.sessions.create!
    render json: SessionSerializer.new(new_session, include: [ :user ]).serializable_hash, status: :created
  end

  # DELETE /api/v1/session — sign out (this device only)
  def destroy
    current_session.destroy!
    head :no_content
  end
end
