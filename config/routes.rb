Rails.application.routes.draw do
  # Define your application routes per the DSL in https://guides.rubyonrails.org/routing.html

  # Reveal health status on /up that returns 200 if the app boots with no exceptions, otherwise 500.
  # Can be used by load balancers and uptime monitors to verify that the app is live.
  get "up" => "rails/health#show", as: :rails_health_check

  # Render dynamic PWA files from app/views/pwa/* (remember to link manifest in application.html.erb)
  # get "manifest" => "rails/pwa#manifest", as: :pwa_manifest
  # get "service-worker" => "rails/pwa#service_worker", as: :pwa_service_worker

  # Shadows Active Storage's upload endpoint, which would store any file from
  # anyone. Images arrive only through the note forms, which check them.
  post "rails/active_storage/direct_uploads", to: ->(_env) { [ 404, {}, [] ] }

  root "notes/notes#index"
  resources :notes, only: %i[index show new create edit update destroy], controller: "notes/notes"
end
