# NO-OP stub pending B2 (search). Ingest may enqueue this; indexing is not complete.
class IndexFindingJob < ApplicationJob
  queue_as :search

  def perform(*)
  end
end
