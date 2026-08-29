namespace :api do
  namespace :v1 do
    post "scans/ingest", to: "scans#ingest"
  end
end
