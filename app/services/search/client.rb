require "elasticsearch"

module Search
  class Client
    class << self
      def instance
        @instance ||= new
      end

      def reset_instance!
        @instance = nil
      end
    end

    def initialize(raw: nil)
      @raw = raw
    end

    def raw
      @raw ||= Elasticsearch::Client.new(url: url, request_timeout: 5)
    end

    def url
      Rails.application.config.x.elasticsearch_url.presence ||
        ENV.fetch("ELASTICSEARCH_URL", "http://localhost:9420")
    end

    def index_exists?(name)
      raw.indices.exists(index: name)
    end

    def create_index(name, body)
      raw.indices.create(index: name, body: body)
    end

    def delete_index(name)
      raw.indices.delete(index: name, ignore: 404)
    end

    def index_document(name, id, body)
      raw.index(index: name, id: id, body: body, refresh: true)
    end

    def delete_document(name, id)
      raw.delete(index: name, id: id, ignore: 404, refresh: true)
    end

    def search(name, body)
      raw.search(index: name, body: body)
    end
  end
end
