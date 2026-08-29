module Api
  module V1
    class AssetsController < Api::V1::BaseController
      def blast_radius
        asset = Asset.find_by(id: params[:id])
        unless asset
          return render json: { error: { code: "not_found", message: "Asset not found" } },
                        status: :not_found
        end

        if params[:dependency_id].present?
          dependency = asset.dependencies.find_by(id: params[:dependency_id])
          unless dependency
            return render json: {
              error: { code: "not_found", message: "Dependency not found on asset" }
            }, status: :not_found
          end
        end

        graph = Graph::BlastRadius.new(
          asset_id: asset.id,
          dependency_id: params[:dependency_id]
        ).call

        render json: {
          data: {
            asset: { id: asset.id, name: asset.name, kind: asset.kind },
            nodes: graph.fetch(:nodes),
            edges: graph.fetch(:edges)
          }
        }
      end
    end
  end
end
