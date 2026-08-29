class GraphSyncJob < ApplicationJob
  queue_as :graph

  def perform(asset_id)
    Graph::Sync.new(asset_id: asset_id).call
  end
end
