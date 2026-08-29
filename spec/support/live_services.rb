# Live-service gates for request specs. Skip only when a real ping fails —
# never on a missing ENV var or a hardcoded pending.
RSpec.shared_context "live elasticsearch" do
  before(:all) do
    unless Search::Client.instance.available?
      skip "Elasticsearch is not reachable at #{Search::Client.instance.url}"
    end
  end
end

RSpec.shared_context "live neo4j" do
  before(:all) do
    unless Graph::Client.available?
      skip "Neo4j is not reachable at #{Warden::Neo4jConfig::URL}"
    end
  end
end
