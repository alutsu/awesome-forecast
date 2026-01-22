Rails.application.routes.draw do
  get "up" => "rails/health#show", as: :rails_health_check

  root "forecasts#index"
  resources :forecasts, only: [ :index ]
  resource :forecast, only: [ :show ]
end
