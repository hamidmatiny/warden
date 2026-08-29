module Api
  module V1
    class ScansController < Api::V1::BaseController
      def ingest
        result = Ingest::GrypeScan.call(ingest_params)
        render json: { data: result }, status: :accepted
      rescue Ingest::GrypeScan::ValidationError => e
        render json: { error: { code: "validation_failed", message: e.message } }, status: :unprocessable_entity
      end

      private

      def ingest_params
        params.permit(
          source: %i[target type],
          matches: [
            vulnerability: %i[id severity description dataSource],
            artifact: %i[name version type purl language]
          ]
        )
      end
    end
  end
end
