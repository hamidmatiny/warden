class CreateDependencies < ActiveRecord::Migration[8.0]
  def change
    create_table :dependencies do |t|
      t.references :asset, null: false, foreign_key: true
      t.string :name
      t.string :version
      t.string :package_type, default: "unknown"
      t.string :purl
      t.string :language

      t.timestamps
    end

    add_index :dependencies, %i[asset_id name version package_type],
              unique: true,
              name: "index_dependencies_on_asset_identity"
  end
end
