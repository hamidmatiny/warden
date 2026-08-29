module Search
  class FindingsQuery
    DEFAULT_PAGE = 1
    DEFAULT_PER_PAGE = 25
    SEARCH_FIELDS = %w[description cve_id package_name asset_name].freeze

    Result = Struct.new(:hits, :total, :page, :per_page, :finding_ids, keyword_init: true)
    Hit = Struct.new(:finding_id, :source, keyword_init: true)

    def initialize(params = {})
      @params = normalize(params)
    end

    def body
      {
        track_total_hits: true,
        query: { bool: bool_query },
        from: from,
        size: per_page
      }
    end

    def page
      value = @params[:page].to_i
      value.positive? ? value : DEFAULT_PAGE
    end

    def per_page
      value = @params[:per_page].to_i
      value.positive? ? value : DEFAULT_PER_PAGE
    end

    def call
      IndexMapping.ensure!
      response = Client.instance.search(IndexMapping.index_name, body)
      parse(response)
    end

    private

    def normalize(params)
      hash =
        if params.respond_to?(:to_unsafe_h)
          params.to_unsafe_h
        else
          params.to_h
        end
      hash.with_indifferent_access
    end

    def bool_query
      clause = {}
      clause[:filter] = filters if filters.any?
      clause[:must] = must if must.any?
      clause
    end

    def filters
      @filters ||= begin
        clauses = []
        clauses << { term: { severity: @params[:severity] } } if @params[:severity].present?
        clauses << { term: { status: @params[:status] } } if @params[:status].present?
        clauses << { term: { asset_id: @params[:asset_id].to_s } } if @params[:asset_id].present?
        clauses << { term: { cve_id: @params[:cve_id] } } if @params[:cve_id].present?
        clauses
      end
    end

    def must
      @must ||=
        if @params[:q].present?
          [{ multi_match: { query: @params[:q], fields: SEARCH_FIELDS } }]
        else
          []
        end
    end

    def from
      (page - 1) * per_page
    end

    def parse(response)
      payload = unwrap(response)
      raw_hits = Array(payload.dig("hits", "hits"))
      hits = raw_hits.map { |hit| build_hit(hit) }
      total = payload.dig("hits", "total", "value") || payload.dig("hits", "total") || 0

      Result.new(
        hits: hits,
        total: total.to_i,
        page: page,
        per_page: per_page,
        finding_ids: hits.map(&:finding_id)
      )
    end

    def build_hit(hit)
      source = unwrap(hit["_source"] || hit[:_source] || {})
      source = source.stringify_keys if source.respond_to?(:stringify_keys)
      id = source["finding_id"].presence || hit["_id"] || hit[:_id]
      Hit.new(finding_id: id.to_i, source: source)
    end

    def unwrap(response)
      return response if response.is_a?(Hash)
      return response.to_h if response.respond_to?(:to_h) && !response.is_a?(Array)
      return response.body if response.respond_to?(:body)

      response
    end
  end
end
