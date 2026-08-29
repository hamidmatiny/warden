class CreateFindings < ActiveRecord::Migration[8.0]
  def change
    create_table :findings do |t|
      t.references :dependency, null: false, foreign_key: true
      t.references :vulnerability, null: false, foreign_key: true
      t.string :status, default: "open"
      t.datetime :first_detected_at
      t.datetime :last_seen_at
      t.datetime :resolved_at

      t.timestamps
    end

    add_index :findings, %i[dependency_id vulnerability_id], unique: true
  end
end
