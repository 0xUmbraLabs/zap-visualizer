Rails.application.routes.draw do
  # Define your application routes per the DSL in https://guides.rubyonrails.org/routing.html

  # Reveal health status on /up that returns 200 if the app boots with no exceptions, otherwise 500.
  # Can be used by load balancers and uptime monitors to verify that the app is live.
  get "up" => "health#up", as: :rails_health_check

  # Render dynamic PWA files from app/views/pwa/*
  get "service-worker" => "rails/pwa#service_worker", as: :pwa_service_worker
  get "manifest" => "rails/pwa#manifest", as: :pwa_manifest

  root "zaps#new"

  get "error", to: redirect("/")

  resource :session, only: [ :new, :create, :destroy ]
  get "login", to: "sessions#new", as: :login
  post "login", to: "sessions#create"
  delete "logout", to: "sessions#destroy", as: :logout

  get "signup", to: redirect("/login"), as: :new_registration
  get "password/reset", to: redirect("/login"), as: :new_password_reset

  resources :zaps, only: [ :show, :create ], param: :npub do
    member do
      post :capture
    end
  end
end
