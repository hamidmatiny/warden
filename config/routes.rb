Rails.application.routes.draw do
  get "up" => "rails/health#show", as: :rails_health_check
  root "dashboards#show"
  draw :api_v1_auth
  draw :api_v1_scans
  draw :api_v1_findings
  draw :api_v1_assets
end
