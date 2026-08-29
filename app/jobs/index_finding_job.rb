class IndexFindingJob < ApplicationJob
  queue_as :search

  def perform(finding_id)
    finding = Finding.includes(:vulnerability, dependency: :asset).find_by(id: finding_id)
    client = Search::Client.instance
    index = Search::IndexMapping.index_name

    if finding
      Search::IndexMapping.ensure!
      client.index_document(index, finding.id, Search::Document.from_finding(finding))
    else
      client.delete_document(index, finding_id)
    end
  end
end
