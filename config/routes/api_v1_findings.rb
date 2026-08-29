namespace :api do
  namespace :v1 do
    resources :findings, only: %i[index show update]
  end
end
