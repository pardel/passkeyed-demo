Rails.application.routes.draw do
  root "home#index"

  # Sign up (passwordless: account first, then add a passkey on the dashboard).
  get  "sign_up", to: "registrations#new", as: :sign_up
  post "sign_up", to: "registrations#create", as: :registration

  # Passwordless sign-in (the assertion ceremony).
  get    "sign_in",         to: "sessions#new",     as: :sign_in
  post   "sign_in",         to: "sessions#create",  as: :session
  post   "sign_in/options", to: "sessions#options", as: :session_options
  delete "sign_out",        to: "sessions#destroy", as: :sign_out

  get "dashboard", to: "dashboard#show", as: :dashboard

  # Passkey registration ceremony + management (requires sign-in).
  resources :passkeys, only: [ :create, :update, :destroy ] do
    post :options, on: :collection
  end

  # Accepting an invitation: the link signs the invited user in so they can
  # register their first passkey.
  get "invitations/:token", to: "invitations#show", as: :invitation

  # Admin area: list users, invite new ones.
  namespace :admin do
    resources :users, only: [ :index ]
    resources :invitations, only: [ :create ]
  end

  # Reveal health status on /up.
  get "up" => "rails/health#show", as: :rails_health_check
end
