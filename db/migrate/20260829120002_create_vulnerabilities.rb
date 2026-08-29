class CreateVulnerabilities < ActiveRecord::Migration[8.0]
  def change
    create_table :vulnerabilities do |t|
      t.string :cve_id, null: false
      t.string :severity, null: false
      t.text :description
      t.string :source

      t.timestamps
    end

    add_index :vulnerabilities, :cve_id, unique: true
  end
end
