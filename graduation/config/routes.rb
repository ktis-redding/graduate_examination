Rails.application.routes.draw do
  # Reveal health status on /up that returns 200 if the app boots with no exceptions, otherwise 500.
  get "up" => "rails/health#show", as: :rails_health_check

  root "meetings#index"

  resource :session, only: %i[new create destroy]
  resource :password, only: %i[edit update]
  resources :users, except: :show

  resources :meetings do
    resources :todos, except: %i[index show] do
      patch :toggle, on: :member
    end
    resources :participations, only: %i[new create destroy]
  end
end
