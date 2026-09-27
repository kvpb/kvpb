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

ActiveRecord::Schema[8.1].define(version: 2026_12_26_143000) do
  create_table "active_storage_attachments", force: :cascade do |t|
    t.bigint "blob_id", null: false
    t.datetime "created_at", null: false
    t.string "name", null: false
    t.bigint "record_id", null: false
    t.string "record_type", null: false
    t.index ["blob_id"], name: "index_active_storage_attachments_on_blob_id"
    t.index ["record_type", "record_id", "name", "blob_id"], name: "index_active_storage_attachments_uniqueness", unique: true
  end

  create_table "active_storage_blobs", force: :cascade do |t|
    t.bigint "byte_size", null: false
    t.string "checksum"
    t.string "content_type"
    t.datetime "created_at", null: false
    t.string "filename", null: false
    t.string "key", null: false
    t.text "metadata"
    t.string "service_name", null: false
    t.index ["key"], name: "index_active_storage_blobs_on_key", unique: true
  end

  create_table "active_storage_variant_records", force: :cascade do |t|
    t.bigint "blob_id", null: false
    t.string "variation_digest", null: false
    t.index ["blob_id", "variation_digest"], name: "index_active_storage_variant_records_uniqueness", unique: true
  end

  create_table "albums", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.text "description"
    t.string "identifier", null: false
    t.string "location"
    t.boolean "map_listed", default: false, null: false
    t.integer "map_photo_id"
    t.string "map_title"
    t.datetime "published_at"
    t.date "taken_from"
    t.date "taken_until"
    t.string "title"
    t.datetime "updated_at", null: false
    t.index ["identifier"], name: "index_albums_on_identifier", unique: true
    t.index ["map_photo_id"], name: "index_albums_on_map_photo_id"
    t.index ["published_at"], name: "index_albums_on_published_at"
    t.index ["taken_until"], name: "index_albums_on_taken_until"
  end

  create_table "articles", force: :cascade do |t|
    t.text "body"
    t.boolean "comments_locked", default: false, null: false
    t.datetime "created_at", null: false
    t.integer "front_page_rank"
    t.string "headline", null: false
    t.string "identifier", null: false
    t.string "kicker"
    t.text "lede"
    t.datetime "published_at"
    t.date "published_on"
    t.string "subheadline"
    t.datetime "updated_at", null: false
    t.index ["front_page_rank"], name: "index_articles_on_front_page_rank"
    t.index ["identifier"], name: "index_articles_on_identifier", unique: true
    t.index ["published_at"], name: "index_articles_on_published_at"
  end

  create_table "comments", force: :cascade do |t|
    t.integer "article_id", null: false
    t.string "author_email"
    t.string "author_name"
    t.text "body", null: false
    t.datetime "created_at", null: false
    t.integer "status", default: 0, null: false
    t.datetime "updated_at", null: false
    t.integer "user_id"
    t.index ["article_id"], name: "index_comments_on_article_id"
    t.index ["user_id"], name: "index_comments_on_user_id"
  end

  create_table "editions", force: :cascade do |t|
    t.integer "article_id", null: false
    t.string "author"
    t.text "body"
    t.text "correction"
    t.datetime "created_at", null: false
    t.datetime "dated_at", null: false
    t.date "dated_on", null: false
    t.string "file_name", null: false
    t.json "found", default: {}, null: false
    t.string "headline"
    t.string "kind", null: false
    t.string "language", null: false
    t.text "patch"
    t.datetime "published_at"
    t.datetime "received_at", null: false
    t.datetime "replaced_at"
    t.string "sha256", null: false
    t.string "subheadline"
    t.datetime "updated_at", null: false
    t.string "zone", null: false
    t.index ["article_id"], name: "index_editions_on_article_id"
    t.index ["file_name"], name: "index_editions_on_file_name", unique: true
    t.index ["published_at"], name: "index_editions_on_published_at"
    t.index ["sha256"], name: "index_editions_on_sha256"
  end

  create_table "gazetteers", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.string "file_name", null: false
    t.json "left_out", default: {}, null: false
    t.datetime "published_at"
    t.datetime "received_at", null: false
    t.datetime "replaced_at"
    t.string "sha256", null: false
    t.datetime "updated_at", null: false
    t.string "zone", null: false
    t.index ["file_name"], name: "index_gazetteers_on_file_name", unique: true
  end

  create_table "honorees", force: :cascade do |t|
    t.date "birth_date"
    t.text "body"
    t.datetime "created_at", null: false
    t.date "death_date"
    t.date "helped_from"
    t.date "helped_until"
    t.text "honor_inscription"
    t.string "identifier", null: false
    t.integer "kind", default: 0, null: false
    t.date "known_from"
    t.date "known_until"
    t.string "name", null: false
    t.datetime "published_at"
    t.datetime "updated_at", null: false
    t.index ["identifier"], name: "index_honorees_on_identifier", unique: true
    t.index ["published_at"], name: "index_honorees_on_published_at"
  end

  create_table "milestones", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.string "date_label"
    t.date "date_label_ends_on"
    t.text "description"
    t.date "ends_on"
    t.boolean "hidden", default: false, null: false
    t.integer "kind", default: 0, null: false
    t.string "location"
    t.string "organization"
    t.date "starts_on", null: false
    t.string "title", null: false
    t.datetime "updated_at", null: false
    t.index ["starts_on"], name: "index_milestones_on_starts_on"
  end

  create_table "passages", force: :cascade do |t|
    t.integer "album_id", null: false
    t.text "body"
    t.datetime "created_at", null: false
    t.string "heading"
    t.integer "position", null: false
    t.datetime "updated_at", null: false
    t.index ["album_id", "position"], name: "index_passages_on_album_id_and_position"
    t.index ["album_id"], name: "index_passages_on_album_id"
  end

  create_table "photo_dwell_events", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.integer "photo_id", null: false
    t.decimal "seconds", precision: 10, scale: 2, null: false
    t.datetime "updated_at", null: false
    t.index ["photo_id"], name: "index_photo_dwell_events_on_photo_id"
  end

  create_table "photos", force: :cascade do |t|
    t.integer "album_id", null: false
    t.string "author"
    t.boolean "author_overridden", default: false, null: false
    t.string "camera"
    t.boolean "camera_overridden", default: false, null: false
    t.datetime "created_at", null: false
    t.decimal "dwell_seconds", precision: 10, scale: 2, default: "0.0", null: false
    t.boolean "featured", default: false, null: false
    t.decimal "latitude", precision: 9, scale: 6
    t.string "lens"
    t.boolean "lens_overridden", default: false, null: false
    t.decimal "longitude", precision: 9, scale: 6
    t.string "place"
    t.boolean "place_overridden", default: false, null: false
    t.integer "podium_place"
    t.integer "position", null: false
    t.datetime "taken_at"
    t.boolean "taken_at_overridden", default: false, null: false
    t.string "title"
    t.datetime "updated_at", null: false
    t.index ["album_id", "podium_place"], name: "index_photos_on_album_id_and_podium_place", unique: true, where: "podium_place IS NOT NULL"
    t.index ["album_id", "position"], name: "index_photos_on_album_id_and_position", unique: true
    t.index ["album_id"], name: "index_photos_on_album_id"
  end

  create_table "places", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.text "description"
    t.date "ends_on"
    t.integer "gazetteer_id"
    t.string "identifier", null: false
    t.string "kind"
    t.float "latitude"
    t.float "longitude"
    t.string "name", null: false
    t.string "origin", default: "file", null: false
    t.integer "position", default: 0, null: false
    t.date "starts_on"
    t.datetime "updated_at", null: false
    t.index ["ends_on"], name: "index_places_on_ends_on"
    t.index ["gazetteer_id"], name: "index_places_on_gazetteer_id"
    t.index ["identifier"], name: "index_places_on_identifier"
  end

  create_table "prints", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.string "identifier", null: false
    t.datetime "published_at"
    t.string "title"
    t.datetime "updated_at", null: false
    t.index ["identifier"], name: "index_prints_on_identifier", unique: true
    t.index ["published_at"], name: "index_prints_on_published_at"
  end

  create_table "sessions", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.string "ip_address"
    t.datetime "updated_at", null: false
    t.string "user_agent"
    t.integer "user_id", null: false
    t.index ["user_id"], name: "index_sessions_on_user_id"
  end

  create_table "settings", force: :cascade do |t|
    t.json "announcements_in", default: ["map"], null: false
    t.json "choices", default: {}, null: false
    t.json "code_pieces_hidden", default: [], null: false
    t.datetime "created_at", null: false
    t.boolean "featured_works_visible", default: false, null: false
    t.boolean "github_visible", default: true, null: false
    t.string "login_token"
    t.json "nav_closes_itself_in", default: ["journal", "gallery", "records", "videos", "code", "map"], null: false
    t.json "parts_hidden", default: [], null: false
    t.string "personal_email"
    t.boolean "registration_enabled", default: false, null: false
    t.boolean "twitter_visible", default: false, null: false
    t.datetime "updated_at", null: false
    t.json "wordmark_stays_in", default: [], null: false
    t.boolean "youtube_visible", default: false, null: false
    t.index ["login_token"], name: "index_settings_on_login_token", unique: true
  end

  create_table "sightings", force: :cascade do |t|
    t.integer "album_id"
    t.datetime "created_at", null: false
    t.integer "photo_id"
    t.integer "place_id", null: false
    t.datetime "updated_at", null: false
    t.string "words"
    t.index ["album_id"], name: "index_sightings_on_album_id", unique: true
    t.index ["photo_id"], name: "index_sightings_on_photo_id", unique: true
    t.index ["place_id"], name: "index_sightings_on_place_id"
  end

  create_table "skills", force: :cascade do |t|
    t.string "badge_url"
    t.integer "category", null: false
    t.datetime "created_at", null: false
    t.string "name", null: false
    t.integer "position", default: 0, null: false
    t.datetime "updated_at", null: false
    t.index ["category", "position"], name: "index_skills_on_category_and_position"
  end

  create_table "users", force: :cascade do |t|
    t.boolean "admin", default: false, null: false
    t.datetime "created_at", null: false
    t.string "email_address", null: false
    t.string "password_digest", null: false
    t.datetime "updated_at", null: false
    t.string "username", null: false
    t.index ["email_address"], name: "index_users_on_email_address", unique: true
    t.index ["username"], name: "index_users_on_username", unique: true
  end

  create_table "year_covers", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.integer "photo_id", null: false
    t.datetime "updated_at", null: false
    t.integer "year"
    t.index ["photo_id"], name: "index_year_covers_on_photo_id"
    t.index ["year"], name: "index_year_covers_on_year", unique: true
  end

  add_foreign_key "active_storage_attachments", "active_storage_blobs", column: "blob_id"
  add_foreign_key "active_storage_variant_records", "active_storage_blobs", column: "blob_id"
  add_foreign_key "albums", "photos", column: "map_photo_id", on_delete: :nullify
  add_foreign_key "comments", "articles"
  add_foreign_key "comments", "users"
  add_foreign_key "editions", "articles"
  add_foreign_key "passages", "albums"
  add_foreign_key "photo_dwell_events", "photos"
  add_foreign_key "photos", "albums"
  add_foreign_key "places", "gazetteers"
  add_foreign_key "sessions", "users"
  add_foreign_key "sightings", "albums", on_delete: :cascade
  add_foreign_key "sightings", "photos", on_delete: :cascade
  add_foreign_key "sightings", "places"
  add_foreign_key "year_covers", "photos", on_delete: :cascade
end
