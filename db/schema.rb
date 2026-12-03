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

ActiveRecord::Schema[8.1].define(version: 2026_12_03_120200) do
  # These are extensions that must be enabled in order to support this database
  enable_extension "pg_catalog.plpgsql"

  # Custom types defined in this database.
  # Note that some types may not work with other database engines. Be careful if changing database.
  create_enum "attendance_record_status", ["present", "absent", "excused"]
  create_enum "member_level", ["white", "yellow", "green", "red"]
  create_enum "payment_method", ["cash", "bank_transfer", "bank_check", "credit_card"]

  create_table "action_mailbox_inbound_emails", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.string "message_checksum", null: false
    t.string "message_id", null: false
    t.integer "status", default: 0, null: false
    t.datetime "updated_at", null: false
    t.index ["message_id", "message_checksum"], name: "index_action_mailbox_inbound_emails_uniqueness", unique: true
  end

  create_table "action_text_rich_texts", force: :cascade do |t|
    t.text "body"
    t.datetime "created_at", null: false
    t.string "name", null: false
    t.bigint "record_id", null: false
    t.string "record_type", null: false
    t.datetime "updated_at", null: false
    t.index ["record_type", "record_id", "name"], name: "index_action_text_rich_texts_uniqueness", unique: true
  end

  create_table "active_storage_attachments", force: :cascade do |t|
    t.bigint "blob_id", null: false
    t.datetime "created_at", precision: nil, null: false
    t.string "name", null: false
    t.bigint "record_id", null: false
    t.string "record_type", null: false
    t.index ["blob_id"], name: "index_active_storage_attachments_on_blob_id"
    t.index ["record_type", "record_id", "name", "blob_id"], name: "index_active_storage_attachments_uniqueness", unique: true
  end

  create_table "active_storage_blobs", force: :cascade do |t|
    t.bigint "byte_size", null: false
    t.string "checksum", null: false
    t.string "content_type"
    t.datetime "created_at", precision: nil, null: false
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

  create_table "attendance_records", force: :cascade do |t|
    t.bigint "attendance_sheet_id", null: false
    t.datetime "created_at", null: false
    t.bigint "member_id", null: false
    t.enum "status", default: "present", null: false, enum_type: "attendance_record_status"
    t.datetime "updated_at", null: false
    t.index ["attendance_sheet_id", "member_id"], name: "index_attendance_records_on_attendance_sheet_id_and_member_id", unique: true
    t.index ["attendance_sheet_id"], name: "index_attendance_records_on_attendance_sheet_id"
    t.index ["member_id"], name: "index_attendance_records_on_member_id"
    t.index ["status"], name: "index_attendance_records_on_status"
  end

  create_table "attendance_sheets", force: :cascade do |t|
    t.bigint "course_id", null: false
    t.datetime "created_at", null: false
    t.date "date", null: false
    t.datetime "updated_at", null: false
    t.index ["course_id", "date"], name: "index_attendance_sheets_on_course_id_and_date", unique: true
    t.index ["course_id"], name: "index_attendance_sheets_on_course_id"
  end

  create_table "auth_sessions", force: :cascade do |t|
    t.bigint "authentication_generation", default: 0, null: false
    t.datetime "created_at", null: false
    t.string "credential_fingerprint", null: false
    t.string "ip_address"
    t.datetime "last_seen_at", null: false
    t.datetime "remembered_until"
    t.datetime "updated_at", null: false
    t.string "user_agent"
    t.bigint "user_id", null: false
    t.index ["last_seen_at"], name: "index_auth_sessions_on_last_seen_at"
    t.index ["remembered_until"], name: "index_auth_sessions_on_remembered_until"
    t.index ["user_id"], name: "index_auth_sessions_on_user_id"
  end

  create_table "billing_invoices", force: :cascade do |t|
    t.decimal "amount", null: false
    t.datetime "completed_at"
    t.datetime "created_at", null: false
    t.string "currency", default: "EUR", null: false
    t.string "customer_reference", null: false
    t.jsonb "customer_snapshot", default: {}, null: false
    t.text "description", null: false
    t.text "error"
    t.bigint "external_id"
    t.bigint "invoiceable_id", null: false
    t.string "invoiceable_type", null: false
    t.date "issue_date", null: false
    t.string "label", null: false
    t.string "number"
    t.string "provider", default: "pennylane", null: false
    t.datetime "requested_at", null: false
    t.string "state", default: "pending", null: false
    t.uuid "sync_token", null: false
    t.jsonb "transaction_reference"
    t.datetime "updated_at", null: false
    t.string "vat_rate", default: "FR_200", null: false
    t.index ["external_id"], name: "index_billing_invoices_on_external_id", unique: true
    t.index ["invoiceable_type", "invoiceable_id"], name: "index_billing_invoices_on_invoiceable_type_and_invoiceable_id", unique: true
    t.index ["state"], name: "index_billing_invoices_on_state"
  end

  create_table "camps", force: :cascade do |t|
    t.boolean "active"
    t.integer "capacity"
    t.datetime "created_at", null: false
    t.date "ends_at"
    t.decimal "external_price", null: false
    t.boolean "open", default: false, null: false
    t.boolean "open_to_externals", default: false, null: false
    t.bigint "platform_id", null: false
    t.decimal "price"
    t.date "starts_at"
    t.string "title"
    t.datetime "updated_at", null: false
    t.boolean "visible_to_externals", default: false, null: false
    t.index ["platform_id"], name: "index_camps_on_platform_id"
  end

  create_table "camps_subscriptions", force: :cascade do |t|
    t.bigint "camp_id"
    t.datetime "created_at", null: false
    t.bigint "subscription_id"
    t.datetime "updated_at", null: false
    t.index ["camp_id", "subscription_id"], name: "index_camps_subscriptions_on_camp_id_and_subscription_id", unique: true
    t.index ["camp_id"], name: "index_camps_subscriptions_on_camp_id"
    t.index ["subscription_id"], name: "index_camps_subscriptions_on_subscription_id"
  end

  create_table "categories", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.integer "max_age", null: false
    t.integer "min_age", null: false
    t.bigint "platform_id", null: false
    t.string "title", null: false
    t.datetime "updated_at", null: false
    t.index ["platform_id"], name: "index_categories_on_platform_id"
    t.index ["title"], name: "index_categories_on_title", unique: true
  end

  create_table "contacts", force: :cascade do |t|
    t.datetime "confirmed_at"
    t.datetime "created_at", null: false
    t.string "email", null: false
    t.datetime "updated_at", null: false
    t.bigint "user_id", null: false
    t.index ["user_id"], name: "index_contacts_on_user_id"
  end

  create_table "course_unavailabilities", force: :cascade do |t|
    t.bigint "course_unavailability_period_id", null: false
    t.bigint "course_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["course_id"], name: "index_course_unavailabilities_on_course_id"
    t.index ["course_unavailability_period_id", "course_id"], name: "index_course_unavailabilities_on_period_and_course", unique: true
    t.index ["course_unavailability_period_id"], name: "idx_on_course_unavailability_period_id_6cb66baea8"
  end

  create_table "course_unavailability_periods", force: :cascade do |t|
    t.bigint "platform_id", null: false
    t.date "starts_on", null: false
    t.date "ends_on", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["platform_id", "starts_on", "ends_on"], name: "index_course_unavailability_periods_on_platform_and_dates"
    t.index ["platform_id"], name: "index_course_unavailability_periods_on_platform_id"
    t.check_constraint "starts_on <= ends_on", name: "course_unavailability_periods_valid_dates"
  end

  create_table "courses", force: :cascade do |t|
    t.boolean "active", default: true
    t.integer "capacity", null: false
    t.bigint "category_id"
    t.datetime "created_at", precision: nil, null: false
    t.string "description"
    t.integer "discovery_capacity"
    t.boolean "discovery_enabled", default: false, null: false
    t.decimal "discovery_price"
    t.boolean "features_attendance_sheet", default: false, null: false
    t.string "title", null: false
    t.datetime "updated_at", precision: nil, null: false
    t.integer "weekday", null: false
    t.index ["category_id"], name: "index_courses_on_category_id"
  end

  create_table "courses_subscriptions", force: :cascade do |t|
    t.bigint "course_id"
    t.datetime "created_at", precision: nil, null: false
    t.bigint "subscription_id"
    t.datetime "updated_at", precision: nil, null: false
    t.index ["course_id"], name: "index_courses_subscriptions_on_course_id"
    t.index ["subscription_id"], name: "index_courses_subscriptions_on_subscription_id"
  end

  create_table "discovery_sessions", force: :cascade do |t|
    t.boolean "active", default: false, null: false
    t.integer "capacity", null: false
    t.bigint "course_id", null: false
    t.datetime "created_at", null: false
    t.date "occurs_on"
    t.boolean "open", default: false, null: false
    t.decimal "price", null: false
    t.datetime "starts_at", null: false
    t.datetime "updated_at", null: false
    t.index ["course_id", "occurs_on"], name: "index_one_discovery_session_per_course_and_date", unique: true, where: "(occurs_on IS NOT NULL)"
    t.index ["course_id"], name: "index_discovery_sessions_on_course_id"
    t.index ["starts_at"], name: "index_discovery_sessions_on_starts_at"
  end

  create_table "members", force: :cascade do |t|
    t.boolean "agreed_to_advertising_right", default: false, null: false
    t.date "birthdate"
    t.string "contact_name"
    t.string "contact_phone_number"
    t.string "contact_relationship"
    t.datetime "created_at", null: false
    t.string "first_name"
    t.string "last_name"
    t.enum "level", default: "white", null: false, enum_type: "member_level"
    t.bigint "platform_id", null: false
    t.datetime "tombstoned_at"
    t.datetime "updated_at", null: false
    t.bigint "user_id"
    t.index ["first_name", "last_name"], name: "index_members_on_first_name_and_last_name"
    t.index ["level"], name: "index_members_on_level"
    t.index ["platform_id"], name: "index_members_on_platform_id"
    t.index ["tombstoned_at"], name: "index_members_on_tombstoned_at"
    t.index ["user_id"], name: "index_members_on_user_id"
  end

  create_table "platforms", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.string "domain", null: false
    t.integer "medical_certificate_validity_seasons", default: 3, null: false
    t.string "name", null: false
    t.datetime "updated_at", null: false
    t.index ["domain"], name: "index_platforms_on_domain", unique: true
    t.index ["name"], name: "index_platforms_on_name", unique: true
    t.check_constraint "medical_certificate_validity_seasons > 0", name: "platforms_medical_certificate_validity_seasons_positive"
  end

  create_table "pricings", force: :cascade do |t|
    t.bigint "category_id", null: false
    t.datetime "created_at", null: false
    t.date "ends_at", null: false
    t.string "name", null: false
    t.jsonb "prices", default: [], null: false
    t.date "starts_at", null: false
    t.datetime "updated_at", null: false
    t.index ["category_id", "starts_at", "ends_at"], name: "index_pricings_on_category_and_period"
    t.index ["category_id"], name: "index_pricings_on_category_id"
    t.check_constraint "starts_at <= ends_at", name: "pricings_starts_at_before_or_equal_ends_at"
  end

  create_table "site_builder_navigation_link_labels", force: :cascade do |t|
    t.bigint "navigation_link_id", null: false
    t.string "locale", null: false
    t.string "text", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index "navigation_link_id, lower((locale)::text)", name: "index_navigation_link_labels_on_link_and_locale", unique: true
  end

  create_table "site_builder_navigation_links", force: :cascade do |t|
    t.bigint "platform_id", null: false
    t.string "type", null: false
    t.string "audience", null: false
    t.integer "position", null: false
    t.string "url", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["platform_id", "type", "position"], name: "idx_on_platform_id_type_position_2f4aaad891"
    t.check_constraint "\"position\" > 0", name: "navigation_links_positive_position"
    t.check_constraint "audience::text = ANY (ARRAY['everyone'::character varying::text, 'signed_in'::character varying::text, 'signed_out'::character varying::text])", name: "navigation_links_valid_audience"
  end

  create_table "subscriptions", force: :cascade do |t|
    t.enum "attendance_status", enum_type: "attendance_record_status"
    t.datetime "created_at", precision: nil, null: false
    t.bigint "discovery_session_id"
    t.datetime "doctor_certified_at"
    t.decimal "fee", null: false
    t.bigint "member_id"
    t.datetime "paid_at"
    t.bigint "parent_subscription_id"
    t.enum "payment_method", enum_type: "payment_method"
    t.integer "status", default: 0
    t.string "stripe_charge_id"
    t.string "stripe_payment_intent_id"
    t.datetime "terms_accepted_at"
    t.string "type", default: "AnnualSubscription", null: false
    t.datetime "updated_at", precision: nil, null: false
    t.integer "year", null: false
    t.datetime "medical_certificate_validated_at"
    t.index ["created_at"], name: "index_subscriptions_on_created_at", order: :desc
    t.index ["discovery_session_id", "member_id"], name: "index_one_subscription_per_discovery_session_and_member", unique: true, where: "(discovery_session_id IS NOT NULL)"
    t.index ["discovery_session_id"], name: "index_subscriptions_on_discovery_session_id"
    t.index ["member_id", "year"], name: "index_one_annual_subscription_per_member_and_year", unique: true, where: "(((type)::text = 'AnnualSubscription'::text) AND (parent_subscription_id IS NULL))"
    t.index ["member_id"], name: "index_subscriptions_on_member_id"
    t.index ["parent_subscription_id"], name: "index_subscriptions_on_parent_subscription_id"
    t.index ["status"], name: "index_subscriptions_on_status"
    t.index ["type"], name: "index_subscriptions_on_type"
    t.index ["year"], name: "index_subscriptions_on_year"
  end

  create_table "training_spot_plan_courses", force: :cascade do |t|
    t.bigint "training_spot_plan_id", null: false
    t.bigint "course_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["course_id"], name: "index_training_spot_plan_courses_on_course_id"
    t.index ["training_spot_plan_id", "course_id"], name: "index_training_spot_plan_courses_on_plan_and_course", unique: true
  end

  create_table "training_spot_plan_stops", force: :cascade do |t|
    t.bigint "training_spot_plan_id", null: false
    t.bigint "training_spot_id", null: false
    t.integer "position", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["training_spot_id"], name: "index_training_spot_plan_stops_on_training_spot_id"
    t.index ["training_spot_plan_id", "position"], name: "index_training_spot_plan_stops_on_plan_and_position", unique: true
    t.check_constraint "\"position\" > 0", name: "training_spot_plan_stops_positive_position"
  end

  create_table "training_spot_plans", force: :cascade do |t|
    t.bigint "platform_id", null: false
    t.string "name", null: false
    t.date "starts_on", null: false
    t.date "ends_on", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["platform_id", "starts_on", "ends_on"], name: "idx_on_platform_id_starts_on_ends_on_0bae2c08cf"
    t.check_constraint "starts_on <= ends_on", name: "training_spot_plans_valid_dates"
  end

  create_table "training_spots", force: :cascade do |t|
    t.bigint "platform_id", null: false
    t.string "name", null: false
    t.decimal "latitude", precision: 10, scale: 7
    t.decimal "longitude", precision: 10, scale: 7
    t.string "map_url"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index "platform_id, lower((name)::text)", name: "index_training_spots_on_platform_and_name", unique: true
    t.check_constraint "(latitude IS NULL) = (longitude IS NULL)", name: "training_spots_coordinates_together"
    t.check_constraint "latitude >= '-90'::integer::numeric AND latitude <= 90::numeric AND longitude >= '-180'::integer::numeric AND longitude <= 180::numeric", name: "training_spots_coordinates_in_range"
  end

  create_table "users", force: :cascade do |t|
    t.string "address"
    t.boolean "admin", default: false, null: false
    t.bigint "authentication_generation", default: 0, null: false
    t.string "city"
    t.boolean "coach", default: false, null: false
    t.datetime "confirmation_sent_at", precision: nil
    t.string "confirmation_token"
    t.datetime "confirmed_at", precision: nil
    t.string "country"
    t.datetime "created_at", precision: nil, null: false
    t.string "email", default: "", null: false
    t.string "encrypted_password", default: "", null: false
    t.integer "failed_attempts", default: 0, null: false
    t.string "first_name", null: false
    t.string "last_name", null: false
    t.datetime "locked_at", precision: nil
    t.bigint "pennylane_customer_id"
    t.string "phone_number"
    t.datetime "remember_created_at", precision: nil
    t.datetime "reset_password_sent_at", precision: nil
    t.string "reset_password_token"
    t.string "stripe_customer_id"
    t.boolean "terms_of_service", default: false
    t.string "unconfirmed_email"
    t.string "unlock_token"
    t.datetime "updated_at", precision: nil, null: false
    t.string "zip_code"
    t.index ["confirmation_token"], name: "index_users_on_confirmation_token", unique: true
    t.index ["email"], name: "index_users_on_email", unique: true
    t.index ["pennylane_customer_id"], name: "index_users_on_pennylane_customer_id", unique: true
    t.index ["reset_password_token"], name: "index_users_on_reset_password_token", unique: true
    t.index ["unlock_token"], name: "index_users_on_unlock_token", unique: true
  end

  add_foreign_key "active_storage_attachments", "active_storage_blobs", column: "blob_id"
  add_foreign_key "active_storage_variant_records", "active_storage_blobs", column: "blob_id"
  add_foreign_key "attendance_records", "attendance_sheets"
  add_foreign_key "attendance_records", "members"
  add_foreign_key "attendance_sheets", "courses"
  add_foreign_key "auth_sessions", "users", on_delete: :cascade
  add_foreign_key "camps", "platforms"
  add_foreign_key "camps_subscriptions", "camps"
  add_foreign_key "camps_subscriptions", "subscriptions"
  add_foreign_key "categories", "platforms"
  add_foreign_key "contacts", "users"
  add_foreign_key "course_unavailabilities", "course_unavailability_periods"
  add_foreign_key "course_unavailabilities", "courses"
  add_foreign_key "course_unavailability_periods", "platforms"
  add_foreign_key "courses", "categories"
  add_foreign_key "courses_subscriptions", "courses"
  add_foreign_key "courses_subscriptions", "subscriptions"
  add_foreign_key "discovery_sessions", "courses"
  add_foreign_key "members", "platforms"
  add_foreign_key "members", "users"
  add_foreign_key "pricings", "categories"
  add_foreign_key "site_builder_navigation_link_labels", "site_builder_navigation_links", column: "navigation_link_id"
  add_foreign_key "site_builder_navigation_links", "platforms"
  add_foreign_key "subscriptions", "discovery_sessions"
  add_foreign_key "subscriptions", "members"
  add_foreign_key "subscriptions", "subscriptions", column: "parent_subscription_id"
  add_foreign_key "training_spot_plan_courses", "courses"
  add_foreign_key "training_spot_plan_courses", "training_spot_plans"
  add_foreign_key "training_spot_plan_stops", "training_spot_plans"
  add_foreign_key "training_spot_plan_stops", "training_spots"
  add_foreign_key "training_spot_plans", "platforms"
  add_foreign_key "training_spots", "platforms"
end
