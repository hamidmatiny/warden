class CreateAssets < ActiveRecord::Migration[8.0]
  def change
    create_table :assets do |t|
      t.string :name, null: false
      t.string :kind, null: false, default: "service"

      t.timestamps
    end

    add_index :assets, :name, unique: true
  end
end
