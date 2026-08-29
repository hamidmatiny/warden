class CreateAssetCalls < ActiveRecord::Migration[8.0]
  def change
    create_table :asset_calls do |t|
      t.references :caller, null: false, foreign_key: { to_table: :assets }
      t.references :callee, null: false, foreign_key: { to_table: :assets }

      t.timestamps
    end

    add_index :asset_calls, %i[caller_id callee_id], unique: true
    add_check_constraint :asset_calls, "caller_id <> callee_id", name: "asset_calls_caller_ne_callee"
  end
end
