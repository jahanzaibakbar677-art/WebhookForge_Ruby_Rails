Rails.application.routes.draw do
  get "/up" => "rails/health#show", as: :rails_health_check

  namespace :api do
    namespace :v1 do
      resource :registration, only: :create
      resource :session, only: :create

      resources :api_keys, only: %i[index create destroy]

      resources :endpoints, only: %i[index show create update destroy] do
        resources :deliveries, only: %i[index], controller: "deliveries"
      end

      resources :events, only: %i[index show create]

      resources :deliveries, only: %i[index show] do
        member do
          post :retry
        end
      end

      resource :dashboard, only: :show
    end
  end
end
