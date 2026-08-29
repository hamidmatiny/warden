namespace :api do
  namespace :v1 do
    resources :assets, only: [] do
      get :blast_radius, on: :member
    end
  end
end
