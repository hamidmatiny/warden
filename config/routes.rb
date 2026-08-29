Rails.application.routes.draw do
  get "up" => "rails/health#show", as: :rails_health_check
  draw :api_v1_auth
  draw :api_v1_scans
  draw :api_v1_findings
  draw :api_v1_assets

  # Vue is built into public/spa/ (vite base /spa/). Static middleware
  # serves /spa/*; the shell must be returned for / and client routes.
  root "dashboards#show"
  get "*path", to: "dashboards#show", constraints: ->(req) {
    !req.path.start_with?("/api/", "/spa/", "/rails/")
  }
end
