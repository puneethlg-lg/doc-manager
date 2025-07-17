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

ActiveRecord::Schema[8.0].define(version: 2025_06_26_115102) do
  # These are extensions that must be enabled in order to support this database
  enable_extension "pg_catalog.plpgsql"

  create_table "active_storage_attachments", force: :cascade do |t|
    t.string "name", null: false
    t.string "record_type", null: false
    t.bigint "record_id", null: false
    t.bigint "blob_id", null: false
    t.datetime "created_at", null: false
    t.index ["blob_id"], name: "index_active_storage_attachments_on_blob_id"
    t.index ["record_type", "record_id", "name", "blob_id"], name: "index_active_storage_attachments_uniqueness", unique: true
  end

  create_table "active_storage_blobs", force: :cascade do |t|
    t.string "key", null: false
    t.string "filename", null: false
    t.string "content_type"
    t.text "metadata"
    t.string "service_name", null: false
    t.bigint "byte_size", null: false
    t.string "checksum"
    t.datetime "created_at", null: false
    t.index ["key"], name: "index_active_storage_blobs_on_key", unique: true
  end

  create_table "active_storage_variant_records", force: :cascade do |t|
    t.bigint "blob_id", null: false
    t.string "variation_digest", null: false
    t.index ["blob_id", "variation_digest"], name: "index_active_storage_variant_records_uniqueness", unique: true
  end

  create_table "customers", force: :cascade do |t|
    t.string "customer_number"
    t.boolean "active", default: true
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["customer_number"], name: "index_customers_on_customer_number"
  end

  create_table "doc_contents", force: :cascade do |t|
    t.bigint "doc_id", null: false
    t.text "full_content", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index "to_tsvector('english'::regconfig, full_content)", name: "add_index_to_doc_content", using: :gin
    t.index ["doc_id"], name: "index_doc_contents_on_doc_id"
  end

  create_table "doc_events", force: :cascade do |t|
    t.bigint "doc_id", null: false
    t.bigint "actor_id", null: false
    t.string "action", null: false
    t.string "record_type"
    t.bigint "record_id"
    t.jsonb "extra", default: "{}", null: false
    t.datetime "occurred_at", default: -> { "CURRENT_TIMESTAMP" }, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["action"], name: "index_doc_events_on_action"
    t.index ["actor_id"], name: "index_doc_events_on_actor_id"
    t.index ["doc_id"], name: "index_doc_events_on_doc_id"
    t.index ["record_type", "record_id"], name: "index_doc_events_on_record"
  end

  create_table "docs", force: :cascade do |t|
    t.string "name"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "path"
    t.jsonb "metadata", default: {}
    t.bigint "user_id"
    t.string "broker_reference"
    t.integer "customer_id"
    t.string "status"
    t.datetime "manual_pdf_uploaded_at"
    t.index ["broker_reference"], name: "index_docs_on_broker_reference"
    t.index ["customer_id"], name: "index_docs_on_customer_id"
    t.index ["status"], name: "index_docs_on_status"
    t.index ["user_id"], name: "index_docs_on_user_id"
  end

  create_table "docs_orgs", force: :cascade do |t|
    t.integer "doc_id"
    t.integer "org_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "document_types", force: :cascade do |t|
    t.string "name"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "orgs", force: :cascade do |t|
    t.string "name"
    t.string "metadata_template"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "orgs_users", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "org_id"
    t.integer "user_id"
  end

  create_table "users", force: :cascade do |t|
    t.string "name"
    t.integer "vfi_track_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "api_key"
    t.boolean "admin", default: false, null: false
  end

  add_foreign_key "active_storage_attachments", "active_storage_blobs", column: "blob_id"
  add_foreign_key "active_storage_variant_records", "active_storage_blobs", column: "blob_id"
  add_foreign_key "doc_contents", "docs"
  add_foreign_key "doc_events", "docs"
  add_foreign_key "doc_events", "users", column: "actor_id"
  add_foreign_key "docs", "users"
end
