require "sidekiq/web"
require "sidekiq/cron/web"

Rails.application.routes.draw do
  resources :orgs do
    resources :users
    resources :docs do
      collection do
        post "upload" => "docs#upload", as: :upload
      end
    end
    post "create_folder" => "docs#create_folder", as: :create_folder
    post "add_metadata" => "docs#add_metadata", as: :add_metadata
    delete "delete_items" => "docs#delete_items", as: :delete_items
    get "search" => "docs#search", as: :search
  end

  resources :document_types

  get "home/about"
  # Define your application routes per the DSL in https://guides.rubyonrails.org/routing.html

  # Reveal health status on /up that returns 200 if the app boots with no exceptions, otherwise 500.
  # Can be used by load balancers and uptime monitors to verify that the app is live.
  get "health_check" => "rails/health#show", as: :rails_health_check

  # Render dynamic PWA files from app/views/pwa
  # get "manifest" => "rails/pwa#manifest", as: :pwa_manifest
  # get "service-worker" => "rails/pwa#service_worker", as: :pwa_service_worker

  # Defines the root path route ("/")
  root "sessions#new"

  get "auth/vfitrack/callback" => "sessions#create", as: :vfitrack_login
  get "/login", to: "sessions#new"
  get "/logout", to: "sessions#logout"

  constraints AdminConstraint  do
    namespace :admin do
      mount Sidekiq::Web => '/sidekiq'
    end
  end
end
