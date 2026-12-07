class Api::V1::FriendRequestsController < ApplicationController
  NOT_PENDING = "This friend request is no longer pending".freeze

  # POST /api/v1/friend_requests — send a friend request
  def create
    authorize FriendRequest

    # The sender is always the signed-in user; only receiver_id comes from the body.
    friend_request = current_user.sent_friend_requests.build(friend_request_params)

    if friend_request.save # runs the sending rules (validations in FriendRequest)
      render json: serialize(friend_request), status: :created
    else
      render_validation_errors(friend_request)
    end
  rescue ActiveRecord::RecordNotUnique
    # Two identical requests at the same moment: both passed the validations,
    # and the database's unique index stopped the second one.
    render_error(:unprocessable_content, FriendRequest::PENDING_EXISTS)
  end

  # PATCH /api/v1/friend_requests/:id/accept
  def accept
    friend_request = find_friend_request
    authorize friend_request # only the receiver (FriendRequestPolicy#accept?)

    if friend_request.accept!
      render json: serialize(friend_request)
    else
      render_error(:unprocessable_content, NOT_PENDING)
    end
  end

  # PATCH /api/v1/friend_requests/:id/reject
  def reject
    friend_request = find_friend_request
    authorize friend_request # only the receiver (FriendRequestPolicy#reject?)

    if friend_request.reject!
      render json: serialize(friend_request)
    else
      render_error(:unprocessable_content, NOT_PENDING)
    end
  end

  # GET /api/v1/friend_requests/incoming — pending requests sent to me
  def incoming
    render_list(policy_scope(FriendRequest).pending.where(receiver: current_user))
  end

  # GET /api/v1/friend_requests/outgoing — pending requests I sent
  def outgoing
    render_list(policy_scope(FriendRequest).pending.where(sender: current_user))
  end

  private

  def friend_request_params
    params.expect(friend_request: [ :receiver_id ])
  end

  # Only requests I sent or received can be found; any other id is a 404.
  def find_friend_request
    policy_scope(FriendRequest).find(params[:id])
  end

  # Newest first, with both users loaded in one query.
  def render_list(requests)
    render json: serialize(requests.includes(:sender, :receiver).order(created_at: :desc, id: :desc))
  end

  def serialize(requests)
    FriendRequestSerializer.new(requests, include: %i[sender receiver]).serializable_hash
  end
end
