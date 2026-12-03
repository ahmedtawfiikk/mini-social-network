Rails.application.routes.draw do
  # Reveal health status on /up that returns 200 if the app boots with no exceptions, otherwise 500.
  # Can be used by load balancers and uptime monitors to verify that the app is live.
  get "up" => "rails/health#show", as: :rails_health_check

  namespace :api do
    namespace :v1 do
      resources :users, only: %i[create]          # POST   /api/v1/users    sign up
      resource :session, only: %i[create destroy] # POST   /api/v1/session  sign in
                                                  # DELETE /api/v1/session  sign out

      resources :posts, only: %i[create] do        # POST /api/v1/posts
        resources :comments, only: %i[create]      # POST /api/v1/posts/:post_id/comments
      end
    end
  end
end
