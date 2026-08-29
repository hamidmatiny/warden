# This file is auto-generated from the current state of the database. Instead
# of editing this file, please use the migrations feature of Active Record to
# incrementally modify your database, and then regenerate this schema definition.
#
# This file is the source Rails uses to define your schema when running `bin/rails
# db:schema:load`. When creating a new database, `bin/rails db:schema:load` tends to
# be faster and is potentially less error prone than running all of your
# migrations from scratch. Old migrations may fail to apply correctly if those
# migrations use external dependencies or application code.
#
# It's strongly recommended that you check this file into your version control system.

ActiveRecord::Schema[8.1].define(version: 2026_08_29_150000) do
  # These are extensions that must be enabled in order to support this database
  enable_extension "pg_catalog.plpgsql"

  create_table "asset_calls", force: :cascade do |t|
    t.bigint "callee_id", null: false
    t.bigint "caller_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["callee_id"], name: "index_asset_calls_on_callee_id"
    t.index ["caller_id", "callee_id"], name: "index_asset_calls_on_caller_id_and_callee_id", unique: true
    t.index ["caller_id"], name: "index_asset_calls_on_caller_id"
    t.check_constraint "caller_id <> callee_id", name: "asset_calls_caller_ne_callee"
  end

  create_table "assets", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.string "kind", default: "service", null: false
    t.string "name", null: false
    t.datetime "updated_at", null: false
    t.index ["name"], name: "index_assets_on_name", unique: true
  end

  create_table "dependencies", force: :cascade do |t|
    t.bigint "asset_id", null: false
    t.datetime "created_at", null: false
    t.string "language"
    t.string "name"
    t.string "package_type", default: "unknown"
    t.string "purl"
    t.datetime "updated_at", null: false
    t.string "version"
    t.index ["asset_id", "name", "version", "package_type"], name: "index_dependencies_on_asset_identity", unique: true
    t.index ["asset_id"], name: "index_dependencies_on_asset_id"
  end

  create_table "findings", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.bigint "dependency_id", null: false
    t.datetime "first_detected_at"
    t.datetime "last_seen_at"
    t.datetime "resolved_at"
    t.string "status", default: "open"
    t.datetime "updated_at", null: false
    t.bigint "vulnerability_id", null: false
    t.index ["dependency_id", "vulnerability_id"], name: "index_findings_on_dependency_id_and_vulnerability_id", unique: true
    t.index ["dependency_id"], name: "index_findings_on_dependency_id"
    t.index ["vulnerability_id"], name: "index_findings_on_vulnerability_id"
  end

  create_table "users", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.string "email", default: "", null: false
    t.string "encrypted_password", default: "", null: false
    t.string "jti", null: false
    t.datetime "updated_at", null: false
    t.index ["email"], name: "index_users_on_email", unique: true
    t.index ["jti"], name: "index_users_on_jti", unique: true
  end

  create_table "vulnerabilities", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.string "cve_id", null: false
    t.text "description"
    t.string "severity", null: false
    t.string "source"
    t.datetime "updated_at", null: false
    t.index ["cve_id"], name: "index_vulnerabilities_on_cve_id", unique: true
  end

  add_foreign_key "asset_calls", "assets", column: "callee_id"
  add_foreign_key "asset_calls", "assets", column: "caller_id"
  add_foreign_key "dependencies", "assets"
  add_foreign_key "findings", "dependencies"
  add_foreign_key "findings", "vulnerabilities"
end
