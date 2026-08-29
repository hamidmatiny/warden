# NO-OP stub pending B3 (graph). Ingest may enqueue this; Neo4j sync is not complete.
class GraphSyncJob < ApplicationJob
  queue_as :graph

  def perform(*)
  end
end
