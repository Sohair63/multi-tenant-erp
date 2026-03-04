Rails.application.routes.draw do
  mount Rswag::Ui::Engine => "/api-docs"
  mount Rswag::Api::Engine => "/api-docs"

  namespace :api do
    post "login", to: "sessions#create"
    resources :orders, only: %i[index show create]
  end

  get "up" => "rails/health#show", as: :rails_health_check
end
