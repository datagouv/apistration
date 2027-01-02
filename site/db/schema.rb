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

ActiveRecord::Schema[8.1].define(version: 2026_12_31_110000) do
  # These are extensions that must be enabled in order to support this database
  enable_extension "btree_gin"
  enable_extension "pg_catalog.plpgsql"
  enable_extension "pgcrypto"

  create_table "access_logs", id: false, force: :cascade do |t|
    t.string "api_version"
    t.boolean "cached", default: false, null: false
    t.string "controller"
    t.string "duration"
    t.jsonb "params", default: {}
    t.string "path", null: false
    t.uuid "request_id", null: false
    t.string "status"
    t.timestamptz "timestamp", null: false
    t.uuid "token_id"
    t.string "ip"
    t.uuid "authorization_request_id"
  end

  create_table "active_storage_attachments", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.string "name", null: false
    t.string "record_type", null: false
    t.uuid "record_id", null: false
    t.uuid "blob_id", null: false
    t.datetime "created_at", null: false
    t.index ["blob_id"], name: "index_active_storage_attachments_on_blob_id"
    t.index ["record_type", "record_id", "name", "blob_id"], name: "index_active_storage_attachments_uniqueness", unique: true
  end

  create_table "active_storage_blobs", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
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

  create_table "active_storage_variant_records", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "blob_id", null: false
    t.string "variation_digest", null: false
    t.index ["blob_id", "variation_digest"], name: "index_active_storage_variant_records_uniqueness", unique: true
  end

  create_table "admin_activities", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "admin_id", null: false
    t.jsonb "after_attributes", default: {}, null: false
    t.jsonb "before_attributes", default: {}, null: false
    t.datetime "created_at", null: false
    t.uuid "entity_id"
    t.string "entity_type"
    t.string "name", null: false
    t.string "namespace", null: false
    t.datetime "updated_at", null: false
    t.index ["admin_id"], name: "index_admin_activities_on_admin_id"
    t.index ["created_at"], name: "index_admin_activities_on_created_at"
    t.index ["entity_type", "entity_id"], name: "index_admin_activities_on_entity"
    t.index ["name"], name: "index_admin_activities_on_name"
    t.index ["namespace"], name: "index_admin_activities_on_namespace"
  end

  create_table "audit_notifications", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.integer "approximate_volume"
    t.string "authorization_request_external_id", null: false
    t.string "contact_emails", default: [], null: false, array: true
    t.datetime "created_at", null: false
    t.string "reason", null: false
    t.string "request_id_access_logs", default: [], null: false, array: true
    t.datetime "updated_at", null: false
    t.index ["authorization_request_external_id"], name: "index_audit_notifications_on_authorization_request_external_id"
    t.index ["created_at"], name: "index_audit_notifications_on_created_at"
  end

  create_table "authorization_request_security_settings", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.boolean "accept_same_siren_recipients", default: false, null: false
    t.boolean "allow_foreign_ips", default: false, null: false
    t.jsonb "allowed_ips", default: []
    t.uuid "authorization_request_id", null: false
    t.datetime "created_at", null: false
    t.integer "rate_limit_per_minute"
    t.jsonb "throttle_overrides", default: {}, null: false
    t.datetime "updated_at", null: false
    t.index ["authorization_request_id"], name: "idx_on_authorization_request_id_89fed8c5c4", unique: true
  end

  create_table "authorization_requests", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.string "api", null: false
    t.datetime "created_at", precision: nil
    t.string "demarche"
    t.string "description"
    t.string "external_id"
    t.jsonb "extra_infos", default: {}
    t.datetime "first_submitted_at", precision: nil
    t.string "intitule"
    t.datetime "last_update", precision: nil
    t.string "previous_external_id"
    t.uuid "public_id"
    t.jsonb "scopes", default: [], null: false
    t.string "siret"
    t.string "status"
    t.datetime "validated_at", precision: nil
    t.datetime "suspended_at"
    t.boolean "needs_follow_up", default: false, null: false
    t.text "follow_up_note"
    t.index ["external_id"], name: "index_authorization_requests_on_external_id", unique: true, where: "(external_id IS NOT NULL)"
    t.index ["scopes"], name: "index_authorization_requests_on_scopes", using: :gin
    t.check_constraint "NOT status::text IS DISTINCT FROM 'draft'::text OR COALESCE(btrim(external_id::text), ''::text) <> ''::text", name: "external_id_required_outside_draft"
  end

  create_table "changelog_subscriptions", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.datetime "created_at", null: false
    t.datetime "disabled_at"
    t.string "scope", null: false
    t.string "unsubscribe_token", null: false
    t.datetime "updated_at", null: false
    t.uuid "user_id", null: false
    t.index ["unsubscribe_token"], name: "index_changelog_subscriptions_on_unsubscribe_token", unique: true
    t.index ["user_id", "scope"], name: "index_changelog_subscriptions_on_user_id_and_scope_active", unique: true, where: "(disabled_at IS NULL)"
  end

  create_table "counted_days", primary_key: "day", id: :date, force: :cascade do |t|
    t.datetime "counted_at", null: false
  end

  create_table "daily_call_counts", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "authorization_request_id", null: false
    t.uuid "token_id"
    t.date "day", null: false
    t.string "ip", null: false
    t.integer "calls_count", null: false
    t.string "country_code"
    t.index ["authorization_request_id", "day", "ip", "token_id"], name: "idx_on_authorization_request_id_day_ip_token_id_50a8eff03d", unique: true
    t.index ["day"], name: "index_daily_call_counts_on_day"
  end

  create_table "editor_contacts", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "editor_id", null: false
    t.string "role", null: false
    t.string "full_name"
    t.string "email"
    t.string "phone"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "first_name"
    t.string "last_name"
    t.index ["editor_id"], name: "index_editor_contacts_on_editor_id"
  end

  create_table "editor_delegation_campaigns", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "editor_id", null: false
    t.string "api", null: false
    t.string "datapass_form_uid", null: false
    t.string "cadre_juridique_url"
    t.boolean "cadre_juridique_document_required", default: false, null: false
    t.boolean "technical_contact_from_editor", default: false, null: false
    t.datetime "last_imported_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "name", null: false
    t.datetime "import_started_at"
    t.jsonb "last_import_report"
    t.index ["editor_id", "name"], name: "index_editor_delegation_campaigns_on_editor_id_and_name", unique: true
  end

  create_table "editor_delegation_requests", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "editor_delegation_campaign_id", null: false
    t.string "siret", null: false
    t.string "contact_email", null: false
    t.uuid "authorization_request_id", null: false
    t.jsonb "data", default: {}, null: false
    t.datetime "imported_at", null: false
    t.datetime "submitted_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.datetime "superseded_at"
    t.boolean "data_protection_officer_from_cnil", default: false, null: false
    t.index ["authorization_request_id"], name: "index_editor_delegation_requests_on_authorization_request_id", unique: true
    t.index ["contact_email"], name: "index_editor_delegation_requests_on_contact_email"
    t.index ["editor_delegation_campaign_id", "siret"], name: "idx_on_editor_delegation_campaign_id_siret_6d9a74dd1c", unique: true
  end

  create_table "editor_delegations", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "authorization_request_id", null: false
    t.datetime "created_at", null: false
    t.string "created_via", default: "manual", null: false
    t.uuid "editor_id", null: false
    t.datetime "revoked_at"
    t.datetime "updated_at", null: false
    t.index ["editor_id", "authorization_request_id"], name: "idx_editor_delegations_editor_ar_active", unique: true, where: "(revoked_at IS NULL)"
  end

  create_table "editor_tokens", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.cidr "allowed_ips", default: [], null: false, array: true
    t.datetime "blacklisted_at"
    t.datetime "created_at", null: false
    t.uuid "editor_id", null: false
    t.integer "exp", null: false
    t.integer "iat"
    t.jsonb "scopes", default: [], null: false
    t.datetime "updated_at", null: false
    t.index ["scopes"], name: "index_editor_tokens_on_scopes", using: :gin
  end

  create_table "editor_use_cases", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "editor_id", null: false
    t.string "use_case"
    t.string "software"
    t.text "software_description"
    t.string "software_url"
    t.string "scopes", default: [], null: false, array: true
    t.integer "data_retention_months"
    t.text "data_recipients"
    t.text "setup_instructions"
    t.string "form_uid"
    t.boolean "security_accreditation"
    t.date "security_accreditation_begin_date"
    t.date "security_accreditation_end_date"
    t.string "mon_service_securise_url"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["editor_id"], name: "index_editor_use_cases_on_editor_id"
    t.index ["form_uid"], name: "index_editor_use_cases_on_form_uid", unique: true, where: "(form_uid IS NOT NULL)"
  end

  create_table "editors", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.jsonb "allowed_ips", default: [], null: false
    t.string "apis", default: [], null: false, array: true
    t.string "contact_email"
    t.string "contact_phone"
    t.boolean "copy_token", default: false, null: false
    t.datetime "created_at", null: false
    t.string "deployment_type"
    t.text "description"
    t.string "domain"
    t.boolean "editor_tokens_ready", default: false, null: false
    t.string "form_uids", default: [], array: true
    t.string "languages"
    t.string "name", null: false
    t.string "role"
    t.text "setup_instructions"
    t.string "siret"
    t.datetime "updated_at", null: false
    t.string "two_factor_status"
    t.date "two_factor_deadline"
    t.string "two_factor_methods", default: [], null: false, array: true
    t.string "hosting_provider"
    t.string "hosting_country"
    t.string "certifications", default: [], null: false, array: true
    t.text "credentials_management"
  end

  create_table "good_job_batches", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.integer "callback_priority"
    t.text "callback_queue_name"
    t.datetime "created_at", null: false
    t.text "description"
    t.datetime "discarded_at"
    t.datetime "enqueued_at"
    t.datetime "finished_at"
    t.text "on_discard"
    t.text "on_finish"
    t.text "on_success"
    t.jsonb "serialized_properties"
    t.datetime "updated_at", null: false
    t.datetime "jobs_finished_at"
    t.index ["created_at", "id"], name: "index_good_job_batches_on_created_at_and_id", order: :desc
    t.index ["finished_at"], name: "index_good_job_batches_on_finished_at", where: "(finished_at IS NOT NULL)"
  end

  create_table "good_job_concurrency_claims", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.uuid "job_id", null: false
    t.uuid "locked_by_id"
    t.integer "state", limit: 2, null: false
    t.text "key", null: false
    t.index ["job_id"], name: "index_good_job_concurrency_claims_on_job_id"
    t.index ["key", "job_id"], name: "index_good_job_concurrency_claims_on_key_and_job_id", unique: true
    t.index ["key", "state", "created_at"], name: "index_good_job_concurrency_claims_for_promotion"
    t.index ["locked_by_id"], name: "index_good_job_concurrency_claims_on_locked_by_id", where: "(locked_by_id IS NOT NULL)"
  end

  create_table "good_job_executions", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "active_job_id", null: false
    t.datetime "created_at", null: false
    t.interval "duration"
    t.text "error"
    t.text "error_backtrace", array: true
    t.integer "error_event", limit: 2
    t.datetime "finished_at"
    t.text "job_class"
    t.uuid "process_id"
    t.text "queue_name"
    t.datetime "scheduled_at"
    t.jsonb "serialized_params"
    t.datetime "updated_at", null: false
    t.index ["active_job_id", "created_at"], name: "index_good_job_executions_on_active_job_id_and_created_at"
    t.index ["created_at"], name: "index_good_job_executions_on_created_at"
    t.index ["process_id", "created_at"], name: "index_good_job_executions_on_process_id_and_created_at"
    t.index ["scheduled_at"], name: "index_good_job_executions_on_scheduled_at"
  end

  create_table "good_job_processes", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.datetime "created_at", null: false
    t.integer "lock_type", limit: 2
    t.jsonb "state"
    t.datetime "updated_at", null: false
  end

  create_table "good_job_settings", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.datetime "created_at", null: false
    t.text "key"
    t.datetime "updated_at", null: false
    t.jsonb "value"
    t.index ["key"], name: "index_good_job_settings_on_key", unique: true
  end

  create_table "good_jobs", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "active_job_id"
    t.uuid "batch_callback_id"
    t.uuid "batch_id"
    t.text "concurrency_key"
    t.datetime "created_at", null: false
    t.datetime "cron_at"
    t.text "cron_key"
    t.text "error"
    t.integer "error_event", limit: 2
    t.integer "executions_count"
    t.datetime "finished_at"
    t.boolean "is_discrete"
    t.text "job_class"
    t.text "labels", array: true
    t.datetime "locked_at"
    t.uuid "locked_by_id"
    t.datetime "performed_at"
    t.integer "priority"
    t.text "queue_name"
    t.uuid "retried_good_job_id"
    t.datetime "scheduled_at"
    t.jsonb "serialized_params"
    t.datetime "updated_at", null: false
    t.integer "lock_type", limit: 2
    t.index ["active_job_id", "created_at"], name: "index_good_jobs_on_active_job_id_and_created_at"
    t.index ["batch_callback_id"], name: "index_good_jobs_on_batch_callback_id", where: "(batch_callback_id IS NOT NULL)"
    t.index ["batch_callback_id"], name: "index_good_jobs_on_batch_callback_id_unfinished", where: "((batch_callback_id IS NOT NULL) AND (finished_at IS NULL))"
    t.index ["batch_id"], name: "index_good_jobs_on_batch_id", where: "(batch_id IS NOT NULL)"
    t.index ["batch_id"], name: "index_good_jobs_on_batch_id_unfinished", where: "((batch_id IS NOT NULL) AND (finished_at IS NULL))"
    t.index ["concurrency_key", "created_at"], name: "index_good_jobs_on_concurrency_key_and_created_at"
    t.index ["concurrency_key"], name: "index_good_jobs_on_concurrency_key_when_unfinished", where: "(finished_at IS NULL)"
    t.index ["created_at"], name: "index_good_jobs_on_created_at"
    t.index ["cron_key", "created_at"], name: "index_good_jobs_on_cron_key_and_created_at_cond", where: "(cron_key IS NOT NULL)"
    t.index ["cron_key", "cron_at"], name: "index_good_jobs_on_cron_key_and_cron_at_cond", unique: true, order: { cron_at: "DESC NULLS LAST" }, where: "(cron_key IS NOT NULL)"
    t.index ["finished_at"], name: "index_good_jobs_jobs_on_finished_at_only", where: "(finished_at IS NOT NULL)"
    t.index ["finished_at"], name: "index_good_jobs_on_discarded", order: :desc, where: "((finished_at IS NOT NULL) AND (error IS NOT NULL))"
    t.index ["id"], name: "index_good_jobs_on_unfinished_or_errored", where: "((finished_at IS NULL) OR (error IS NOT NULL))"
    t.index ["job_class", "finished_at"], name: "index_good_jobs_on_discarded_job_class", where: "((finished_at IS NOT NULL) AND (error IS NOT NULL))"
    t.index ["job_class"], name: "index_good_jobs_on_job_class"
    t.index ["labels"], name: "index_good_jobs_on_labels", where: "(labels IS NOT NULL)", using: :gin
    t.index ["locked_by_id"], name: "index_good_jobs_on_locked_by_id", where: "(locked_by_id IS NOT NULL)"
    t.index ["priority", "created_at"], name: "index_good_job_jobs_for_candidate_lookup", where: "(finished_at IS NULL)"
    t.index ["priority", "scheduled_at", "id"], name: "index_good_jobs_for_candidate_dequeue_unlocked", where: "((finished_at IS NULL) AND (locked_by_id IS NULL))"
    t.index ["priority", "scheduled_at", "id"], name: "index_good_jobs_on_priority_scheduled_at_unfinished", where: "(finished_at IS NULL)"
    t.index ["queue_name", "priority", "created_at"], name: "index_good_jobs_dequeue_by_queue", where: "((finished_at IS NULL) AND (locked_by_id IS NULL))"
    t.index ["queue_name", "priority", "scheduled_at"], name: "index_good_jobs_dequeue_by_queue_scheduled_at", where: "((finished_at IS NULL) AND (locked_by_id IS NULL))"
    t.index ["queue_name", "scheduled_at", "id"], name: "index_good_jobs_on_queue_name_priority_scheduled_at_unfinished", where: "(finished_at IS NULL)"
    t.index ["queue_name"], name: "index_good_jobs_on_queue_name"
    t.index ["scheduled_at", "queue_name"], name: "index_good_jobs_on_scheduled_at_and_queue_name"
    t.index ["scheduled_at"], name: "index_good_jobs_on_scheduled_at", where: "(finished_at IS NULL)"
  end

  create_table "ignored_security_problems", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "authorization_request_id", null: false
    t.uuid "admin_id", null: false
    t.string "problem", null: false
    t.text "reason", null: false
    t.string "known_facts", default: [], null: false, array: true
    t.datetime "expires_at", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["admin_id"], name: "index_ignored_security_problems_on_admin_id"
    t.index ["authorization_request_id", "problem"], name: "idx_on_authorization_request_id_problem_f6e9177284", unique: true
  end

  create_table "magic_links", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.string "access_token", null: false
    t.datetime "created_at", null: false
    t.string "email", null: false
    t.datetime "expires_at", precision: nil, null: false
    t.uuid "token_id"
    t.datetime "updated_at", null: false
    t.index ["access_token"], name: "index_magic_links_on_access_token", unique: true
    t.index ["token_id"], name: "index_magic_links_on_token_id"
  end

  create_table "oauth_access_grants", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "application_id", null: false
    t.string "code_challenge"
    t.string "code_challenge_method"
    t.datetime "created_at", null: false
    t.integer "expires_in", null: false
    t.text "redirect_uri", null: false
    t.uuid "resource_owner_id", null: false
    t.datetime "revoked_at"
    t.string "scopes", default: "", null: false
    t.string "state"
    t.string "token", null: false
    t.jsonb "token_ids", default: [], null: false
    t.index ["application_id"], name: "index_oauth_access_grants_on_application_id"
    t.index ["resource_owner_id"], name: "index_oauth_access_grants_on_resource_owner_id"
    t.index ["token"], name: "index_oauth_access_grants_on_token", unique: true
  end

  create_table "oauth_access_tokens", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "application_id", null: false
    t.datetime "created_at", null: false
    t.integer "expires_in"
    t.string "previous_refresh_token", default: "", null: false
    t.string "refresh_token"
    t.uuid "resource_owner_id"
    t.datetime "revoked_at"
    t.string "scopes"
    t.string "token", null: false
    t.jsonb "token_ids", default: [], null: false
    t.index ["application_id"], name: "index_oauth_access_tokens_on_application_id"
    t.index ["refresh_token"], name: "index_oauth_access_tokens_on_refresh_token", unique: true
    t.index ["resource_owner_id"], name: "index_oauth_access_tokens_on_resource_owner_id"
    t.index ["token"], name: "index_oauth_access_tokens_on_token", unique: true
  end

  create_table "oauth_applications", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.boolean "confidential", default: true, null: false
    t.datetime "created_at", null: false
    t.string "name", null: false
    t.text "redirect_uri", null: false
    t.string "scopes", default: "", null: false
    t.string "secret", null: false
    t.string "uid", null: false
    t.datetime "updated_at", null: false
    t.index ["uid"], name: "index_oauth_applications_on_uid", unique: true
  end

  create_table "organizations", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.datetime "created_at", null: false
    t.jsonb "insee_payload", default: {}
    t.boolean "insee_not_found", default: false, null: false
    t.datetime "last_insee_payload_updated_at"
    t.string "siret", null: false
    t.datetime "updated_at", null: false
    t.index ["siret"], name: "index_organizations_on_siret", unique: true
    t.check_constraint "length(siret::text) = 14", name: "siret_length_check"
  end

  create_table "prolong_token_wizards", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.boolean "contact_metier"
    t.boolean "contact_technique"
    t.datetime "created_at", null: false
    t.string "owner"
    t.boolean "project_purpose"
    t.integer "status"
    t.uuid "token_id", null: false
    t.datetime "updated_at", null: false
    t.index ["token_id"], name: "index_prolong_token_wizards_on_token_id"
  end

  create_table "provider_incident_notifications", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "admin_id", null: false
    t.string "namespace", null: false
    t.string "provider_uid", null: false
    t.string "subject", null: false
    t.text "body", null: false
    t.string "recipient_emails", default: [], null: false, array: true
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["admin_id"], name: "index_provider_incident_notifications_on_admin_id"
    t.index ["namespace", "created_at"], name: "idx_on_namespace_created_at_6b20055a6d"
  end

  create_table "provider_members", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "user_id", null: false
    t.string "provider_uid", null: false
    t.string "kind", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["provider_uid"], name: "index_provider_members_on_provider_uid"
    t.index ["user_id", "provider_uid"], name: "index_provider_members_on_user_id_and_provider_uid", unique: true
  end

  create_table "telex_entries", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.string "author_email", null: false
    t.string "author_role", null: false
    t.datetime "created_at", null: false
    t.jsonb "details", default: {}, null: false
    t.string "event_name", null: false
    t.string "impersonated_email"
    t.string "namespace"
    t.jsonb "target", default: {}, null: false
    t.index ["created_at"], name: "index_telex_entries_on_created_at"
  end

  create_table "tokens", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.cidr "allowed_ips", default: [], null: false, array: true
    t.string "authorization_request_id"
    t.uuid "authorization_request_model_id", null: false
    t.datetime "blacklisted_at"
    t.datetime "created_at", precision: nil, null: false
    t.uuid "creator_id"
    t.jsonb "days_left_notification_sent", default: [], null: false
    t.integer "exp", null: false
    t.jsonb "extra_info", default: {}
    t.integer "iat"
    t.boolean "mcp", default: false, null: false
    t.string "name", default: "Jeton principal", null: false
    t.jsonb "scopes", default: [], null: false
    t.string "temp_use_case"
    t.datetime "updated_at", precision: nil, null: false
    t.boolean "used", default: false, null: false
    t.string "version"
    t.index ["created_at"], name: "index_tokens_on_created_at"
    t.index ["exp"], name: "index_tokens_on_exp"
    t.index ["iat"], name: "index_tokens_on_iat"
    t.index ["scopes"], name: "index_tokens_on_scopes", using: :gin
  end

  create_table "user_authorization_request_roles", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "authorization_request_id", null: false
    t.datetime "created_at", null: false
    t.string "role", null: false
    t.datetime "updated_at", null: false
    t.uuid "user_id", null: false
    t.index ["authorization_request_id", "role"], name: "index_user_authorization_request_roles_on_ar_id_and_role", unique: true
    t.index ["user_id", "authorization_request_id", "role"], name: "index_authorization_id_user_id_role", unique: true
  end

  create_table "user_request_subscriptions", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "user_id", null: false
    t.string "api", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["user_id", "api"], name: "index_user_request_subscriptions_on_user_id_and_api", unique: true
  end

  create_table "user_requests", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.string "kind", null: false
    t.string "status", default: "pending", null: false
    t.string "api", null: false
    t.string "target_type", null: false
    t.uuid "target_id", null: false
    t.uuid "requester_id", null: false
    t.jsonb "before", default: {}, null: false
    t.jsonb "after", default: {}, null: false
    t.uuid "reviewer_id"
    t.datetime "reviewed_at"
    t.text "refusal_reason"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["api", "status", "created_at"], name: "index_user_requests_on_api_and_status_and_created_at"
    t.index ["kind", "target_type", "target_id"], name: "index_user_requests_on_pending_target", unique: true, where: "((status)::text = 'pending'::text)"
    t.index ["requester_id"], name: "index_user_requests_on_requester_id"
    t.index ["reviewer_id"], name: "index_user_requests_on_reviewer_id"
    t.index ["target_type", "target_id"], name: "index_user_requests_on_target"
  end

  create_table "users", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.datetime "created_at", precision: nil, null: false
    t.uuid "editor_id"
    t.string "email"
    t.string "first_name"
    t.string "last_name"
    t.string "oauth_api_gouv_id"
    t.string "phone_number"
    t.string "provider_uids", default: [], null: false, array: true
    t.boolean "tokens_newly_transfered", default: false
    t.datetime "updated_at", precision: nil, null: false
    t.index ["created_at"], name: "index_users_on_created_at"
    t.index ["editor_id"], name: "index_users_on_editor_id"
    t.index ["email"], name: "index_users_on_email", unique: true
  end

  add_foreign_key "active_storage_attachments", "active_storage_blobs", column: "blob_id"
  add_foreign_key "active_storage_variant_records", "active_storage_blobs", column: "blob_id"
  add_foreign_key "admin_activities", "users", column: "admin_id"
  add_foreign_key "authorization_request_security_settings", "authorization_requests"
  add_foreign_key "changelog_subscriptions", "users", validate: false
  add_foreign_key "daily_call_counts", "authorization_requests", on_delete: :cascade
  add_foreign_key "editor_contacts", "editors"
  add_foreign_key "editor_delegation_campaigns", "editors"
  add_foreign_key "editor_delegation_requests", "authorization_requests"
  add_foreign_key "editor_delegation_requests", "editor_delegation_campaigns"
  add_foreign_key "editor_delegations", "authorization_requests"
  add_foreign_key "editor_delegations", "editors"
  add_foreign_key "editor_use_cases", "editors"
  add_foreign_key "ignored_security_problems", "authorization_requests", on_delete: :cascade
  add_foreign_key "ignored_security_problems", "users", column: "admin_id"
  add_foreign_key "magic_links", "tokens"
  add_foreign_key "oauth_access_grants", "oauth_applications", column: "application_id"
  add_foreign_key "oauth_access_grants", "users", column: "resource_owner_id"
  add_foreign_key "oauth_access_tokens", "oauth_applications", column: "application_id"
  add_foreign_key "oauth_access_tokens", "users", column: "resource_owner_id"
  add_foreign_key "provider_incident_notifications", "users", column: "admin_id"
  add_foreign_key "provider_members", "users"
  add_foreign_key "user_authorization_request_roles", "authorization_requests"
  add_foreign_key "user_authorization_request_roles", "users"
  add_foreign_key "user_request_subscriptions", "users"
  add_foreign_key "user_requests", "users", column: "requester_id"
  add_foreign_key "user_requests", "users", column: "reviewer_id"

  create_view "admin_apientreprise_#{Rails.env}_access_logs_consumption_summary", sql_definition: <<-SQL
      SELECT date(al."timestamp") AS date,
          CASE
              WHEN (ar.external_id IS NOT NULL) THEN 'token'::text
              ELSE 'france_connect'::text
          END AS source_type,
      COALESCE(ar.external_id, (((al.params -> 'france_connect_client'::text) ->> 'id'::text))::character varying) AS source_id,
      al.controller AS api,
      max((u.email)::text) AS email_demandeur,
      max((ar.demarche)::text) AS demarche,
      count(*) AS appels_totaux,
      sum(
          CASE
              WHEN ((al.status)::text = '200'::text) THEN 1
              ELSE 0
          END) AS appels_succes,
      sum(
          CASE
              WHEN ((al.status)::text = '404'::text) THEN 1
              ELSE 0
          END) AS appels_echecs,
      sum(
          CASE
              WHEN al.cached THEN 1
              ELSE 0
          END) AS appels_cache,
      count(DISTINCT COALESCE((al.params ->> 'hashed_params'::text), (al.path)::text)) AS appels_uniques,
      (count(*) - count(DISTINCT COALESCE((al.params ->> 'hashed_params'::text), (al.path)::text))) AS appels_non_uniques,
      avg(
          CASE
              WHEN ((al.status)::text = ANY ((ARRAY['200'::character varying, '404'::character varying])::text[])) THEN (al.duration)::double precision
              ELSE NULL::double precision
          END) AS avg_duration,
      sum(
          CASE
              WHEN (((al.api_version)::text ~ '^v([3-9]|[1-9][0-9]+)$'::text) AND ((al.status)::text = ANY ((ARRAY['502'::character varying, '504'::character varying])::text[]))) THEN 1
              WHEN (((al.api_version)::text = 'v2'::text) AND ((al.status)::text = ANY ((ARRAY['503'::character varying, '504'::character varying])::text[]))) THEN 1
              ELSE 0
          END) AS appels_erreurs_fournisseur
     FROM ((((access_logs al
       LEFT JOIN tokens t ON ((al.token_id = t.id)))
       LEFT JOIN authorization_requests ar ON ((t.authorization_request_model_id = ar.id)))
       LEFT JOIN user_authorization_request_roles uar ON (((ar.id = uar.authorization_request_id) AND ((uar.role)::text = 'demandeur'::text))))
       LEFT JOIN users u ON ((u.id = uar.user_id)))
    WHERE ((al."timestamp" >= (now() + 'P-1Y-6M'::interval)) AND ((COALESCE(al.status, ''::character varying))::text <> ALL ((ARRAY['401'::character varying, '403'::character varying])::text[])) AND (((COALESCE(al.status, ''::character varying))::text <> '503'::text) OR ((al.api_version)::text = 'v2'::text)) AND ((al.controller)::text <> ALL ((ARRAY['uptime'::character varying, 'ping'::character varying, 'errors'::character varying, 'api_particulier/introspect'::character varying, 'api_entreprise/proxied_files'::character varying, 'api_particulier/ping_providers'::character varying, 'api_entreprise/ping_providers'::character varying, 'api_entreprise/inpi_proxy'::character varying, 'api_particulier/france_connect_jwks'::character varying])::text[])))
    GROUP BY (date(al."timestamp")), ar.external_id, COALESCE(ar.external_id, (((al.params -> 'france_connect_client'::text) ->> 'id'::text))::character varying), al.controller;
  SQL
end
