require "elasticsearch"

# Official client (Gemfile: gem "elasticsearch", require: false).
# Compose publishes ES on 9420; in-network URL is http://elasticsearch:9200.
Rails.application.config.x.elasticsearch_url =
  ENV.fetch("ELASTICSEARCH_URL", "http://localhost:9420")
