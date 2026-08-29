module Search
  class IndexMapping
    INDEX_PREFIX = "warden_findings"

    PROPERTIES = {
      finding_id: { type: "keyword" },
      status: { type: "keyword" },
      severity: { type: "keyword" },
      cve_id: { type: "keyword" },
      asset_id: { type: "keyword" },
      asset_name: { type: "text" },
      asset_kind: { type: "keyword" },
      package_name: { type: "text" },
      package_version: { type: "keyword" },
      description: { type: "text" },
      source: { type: "keyword" },
      first_detected_at: { type: "date" },
      last_seen_at: { type: "date" },
      resolved_at: { type: "date" },
      dependency_id: { type: "keyword" },
      package_type: { type: "keyword" },
      purl: { type: "keyword" }
    }.freeze

    def self.index_name
      Rails.env.test? ? "#{INDEX_PREFIX}_test" : INDEX_PREFIX
    end

    def self.ensure!
      return if Client.instance.index_exists?(index_name)

      Client.instance.create_index(index_name, mappings: { properties: PROPERTIES })
    rescue StandardError
      raise unless Client.instance.index_exists?(index_name)
    end

    def self.reset!
      Client.instance.delete_index(index_name)
      ensure!
    end
  end
end
