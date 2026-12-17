-- ============================================================================
-- CampusConnect — Supabase PostgreSQL Schema
-- ============================================================================
-- Matches all 14 Laravel migrations in backend/database/migrations 1-to-1.
-- You can EITHER:
--   1. Run this file in Supabase Dashboard -> SQL Editor (then seed.sql), OR
--   2. Let the Laravel backend run `php artisan migrate --force --seed`.
--
-- Running this file ALSO populates Laravel's `public.migrations` table so
-- subsequent `php artisan migrate --force` calls on Railway succeed cleanly
-- without "relation already exists" errors.
-- ============================================================================

BEGIN;

-- 1. Users, password resets, sessions
CREATE TABLE IF NOT EXISTS public.users (
    id BIGSERIAL PRIMARY KEY,
    name VARCHAR(255) NOT NULL,
    email VARCHAR(255) NOT NULL,
    email_verified_at TIMESTAMP(0) WITHOUT TIME ZONE NULL,
    password VARCHAR(255) NOT NULL,
    student_id VARCHAR(20) NULL,
    role VARCHAR(255) NOT NULL DEFAULT 'student',
    profile_photo VARCHAR(255) NULL,
    remember_token VARCHAR(100) NULL,
    created_at TIMESTAMP(0) WITHOUT TIME ZONE NULL,
    updated_at TIMESTAMP(0) WITHOUT TIME ZONE NULL,
    CONSTRAINT users_email_unique UNIQUE (email),
    CONSTRAINT users_role_check CHECK (role IN ('student', 'admin', 'faculty'))
);

CREATE TABLE IF NOT EXISTS public.password_reset_tokens (
    email VARCHAR(255) PRIMARY KEY,
    token VARCHAR(255) NOT NULL,
    created_at TIMESTAMP(0) WITHOUT TIME ZONE NULL
);

CREATE TABLE IF NOT EXISTS public.sessions (
    id VARCHAR(255) PRIMARY KEY,
    user_id BIGINT NULL,
    ip_address VARCHAR(45) NULL,
    user_agent TEXT NULL,
    payload TEXT NOT NULL,
    last_activity INTEGER NOT NULL
);
CREATE INDEX IF NOT EXISTS sessions_user_id_index ON public.sessions (user_id);
CREATE INDEX IF NOT EXISTS sessions_last_activity_index ON public.sessions (last_activity);

-- 2. Laravel cache tables
CREATE TABLE IF NOT EXISTS public.cache (
    key VARCHAR(255) PRIMARY KEY,
    value TEXT NOT NULL,
    expiration BIGINT NOT NULL
);
CREATE INDEX IF NOT EXISTS cache_expiration_index ON public.cache (expiration);

CREATE TABLE IF NOT EXISTS public.cache_locks (
    key VARCHAR(255) PRIMARY KEY,
    owner VARCHAR(255) NOT NULL,
    expiration BIGINT NOT NULL
);
CREATE INDEX IF NOT EXISTS cache_locks_expiration_index ON public.cache_locks (expiration);

-- 3. Laravel queue / job tables
CREATE TABLE IF NOT EXISTS public.jobs (
    id BIGSERIAL PRIMARY KEY,
    queue VARCHAR(255) NOT NULL,
    payload TEXT NOT NULL,
    attempts SMALLINT NOT NULL,
    reserved_at INTEGER NULL,
    available_at INTEGER NOT NULL,
    created_at INTEGER NOT NULL
);
CREATE INDEX IF NOT EXISTS jobs_queue_index ON public.jobs (queue);

CREATE TABLE IF NOT EXISTS public.job_batches (
    id VARCHAR(255) PRIMARY KEY,
    name VARCHAR(255) NOT NULL,
    total_jobs INTEGER NOT NULL,
    pending_jobs INTEGER NOT NULL,
    failed_jobs INTEGER NOT NULL,
    failed_job_ids TEXT NOT NULL,
    options TEXT NULL,
    cancelled_at INTEGER NULL,
    created_at INTEGER NOT NULL,
    finished_at INTEGER NULL
);

CREATE TABLE IF NOT EXISTS public.failed_jobs (
    id BIGSERIAL PRIMARY KEY,
    uuid VARCHAR(255) NOT NULL,
    connection TEXT NOT NULL,
    queue TEXT NOT NULL,
    payload TEXT NOT NULL,
    exception TEXT NOT NULL,
    failed_at TIMESTAMP(0) WITHOUT TIME ZONE NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT failed_jobs_uuid_unique UNIQUE (uuid)
);
CREATE INDEX IF NOT EXISTS failed_jobs_connection_queue_failed_at_index
    ON public.failed_jobs (connection, queue, failed_at);

-- 4. Laravel Sanctum personal access tokens
CREATE TABLE IF NOT EXISTS public.personal_access_tokens (
    id BIGSERIAL PRIMARY KEY,
    tokenable_type VARCHAR(255) NOT NULL,
    tokenable_id BIGINT NOT NULL,
    name TEXT NOT NULL,
    token VARCHAR(64) NOT NULL,
    abilities TEXT NULL,
    last_used_at TIMESTAMP(0) WITHOUT TIME ZONE NULL,
    expires_at TIMESTAMP(0) WITHOUT TIME ZONE NULL,
    created_at TIMESTAMP(0) WITHOUT TIME ZONE NULL,
    updated_at TIMESTAMP(0) WITHOUT TIME ZONE NULL,
    CONSTRAINT personal_access_tokens_token_unique UNIQUE (token)
);
CREATE INDEX IF NOT EXISTS personal_access_tokens_tokenable_type_tokenable_id_index
    ON public.personal_access_tokens (tokenable_type, tokenable_id);
CREATE INDEX IF NOT EXISTS personal_access_tokens_expires_at_index
    ON public.personal_access_tokens (expires_at);

-- 5. Announcements
CREATE TABLE IF NOT EXISTS public.announcements (
    id BIGSERIAL PRIMARY KEY,
    user_id BIGINT NOT NULL,
    title VARCHAR(255) NOT NULL,
    body TEXT NOT NULL,
    category VARCHAR(100) NOT NULL,
    priority VARCHAR(255) NOT NULL DEFAULT 'medium',
    is_pinned BOOLEAN NOT NULL DEFAULT FALSE,
    expires_at TIMESTAMP(0) WITHOUT TIME ZONE NULL,
    created_at TIMESTAMP(0) WITHOUT TIME ZONE NULL,
    updated_at TIMESTAMP(0) WITHOUT TIME ZONE NULL,
    CONSTRAINT announcements_user_id_foreign
        FOREIGN KEY (user_id) REFERENCES public.users (id) ON DELETE CASCADE,
    CONSTRAINT announcements_priority_check CHECK (priority IN ('low', 'medium', 'high'))
);
CREATE INDEX IF NOT EXISTS announcements_category_index ON public.announcements (category);
CREATE INDEX IF NOT EXISTS announcements_is_pinned_index ON public.announcements (is_pinned);

-- 6. Events
CREATE TABLE IF NOT EXISTS public.events (
    id BIGSERIAL PRIMARY KEY,
    user_id BIGINT NOT NULL,
    title VARCHAR(255) NOT NULL,
    description TEXT NOT NULL,
    location VARCHAR(255) NOT NULL,
    event_date DATE NOT NULL,
    time_start TIME(0) WITHOUT TIME ZONE NOT NULL,
    time_end TIME(0) WITHOUT TIME ZONE NULL,
    capacity INTEGER NOT NULL DEFAULT 50,
    category VARCHAR(100) NOT NULL,
    status VARCHAR(20) NOT NULL DEFAULT 'upcoming',
    is_free BOOLEAN NOT NULL DEFAULT TRUE,
    contact_email VARCHAR(255) NULL,
    registration_deadline DATE NULL,
    created_at TIMESTAMP(0) WITHOUT TIME ZONE NULL,
    updated_at TIMESTAMP(0) WITHOUT TIME ZONE NULL,
    CONSTRAINT events_user_id_foreign
        FOREIGN KEY (user_id) REFERENCES public.users (id) ON DELETE CASCADE
);

-- 7. Event RSVPs
CREATE TABLE IF NOT EXISTS public.event_rsvps (
    id BIGSERIAL PRIMARY KEY,
    user_id BIGINT NOT NULL,
    event_id BIGINT NOT NULL,
    status VARCHAR(255) NOT NULL DEFAULT 'confirmed',
    rsvp_at TIMESTAMP(0) WITHOUT TIME ZONE NOT NULL DEFAULT CURRENT_TIMESTAMP,
    created_at TIMESTAMP(0) WITHOUT TIME ZONE NULL,
    updated_at TIMESTAMP(0) WITHOUT TIME ZONE NULL,
    CONSTRAINT event_rsvps_user_id_foreign
        FOREIGN KEY (user_id) REFERENCES public.users (id) ON DELETE CASCADE,
    CONSTRAINT event_rsvps_event_id_foreign
        FOREIGN KEY (event_id) REFERENCES public.events (id) ON DELETE CASCADE,
    CONSTRAINT event_rsvps_user_id_event_id_unique UNIQUE (user_id, event_id),
    CONSTRAINT event_rsvps_status_check CHECK (status IN ('confirmed', 'cancelled', 'attended'))
);

-- 8. Class Schedules
CREATE TABLE IF NOT EXISTS public.schedules (
    id BIGSERIAL PRIMARY KEY,
    user_id BIGINT NOT NULL,
    subject_code VARCHAR(20) NOT NULL,
    subject_name VARCHAR(255) NOT NULL,
    instructor VARCHAR(255) NOT NULL,
    day VARCHAR(20) NOT NULL,
    time_start TIME(0) WITHOUT TIME ZONE NOT NULL,
    time_end TIME(0) WITHOUT TIME ZONE NOT NULL,
    room VARCHAR(50) NOT NULL,
    units SMALLINT NOT NULL DEFAULT 3,
    semester VARCHAR(20) NOT NULL,
    school_year VARCHAR(20) NOT NULL,
    created_at TIMESTAMP(0) WITHOUT TIME ZONE NULL,
    updated_at TIMESTAMP(0) WITHOUT TIME ZONE NULL,
    CONSTRAINT schedules_user_id_foreign
        FOREIGN KEY (user_id) REFERENCES public.users (id) ON DELETE CASCADE
);

-- 9. Notifications
CREATE TABLE IF NOT EXISTS public.notifications (
    id BIGSERIAL PRIMARY KEY,
    user_id BIGINT NOT NULL,
    title VARCHAR(255) NOT NULL,
    message TEXT NOT NULL,
    type VARCHAR(255) NOT NULL DEFAULT 'info',
    is_read BOOLEAN NOT NULL DEFAULT FALSE,
    read_at TIMESTAMP(0) WITHOUT TIME ZONE NULL,
    action_url VARCHAR(255) NULL,
    created_at TIMESTAMP(0) WITHOUT TIME ZONE NULL,
    updated_at TIMESTAMP(0) WITHOUT TIME ZONE NULL,
    CONSTRAINT notifications_user_id_foreign
        FOREIGN KEY (user_id) REFERENCES public.users (id) ON DELETE CASCADE,
    CONSTRAINT notifications_type_check CHECK (type IN ('info', 'warning', 'success', 'alert'))
);

-- 10. Chatbot Messages
CREATE TABLE IF NOT EXISTS public.chatbot_messages (
    id BIGSERIAL PRIMARY KEY,
    user_id BIGINT NOT NULL,
    role VARCHAR(255) NOT NULL,
    message TEXT NOT NULL,
    conversation_id VARCHAR(100) NULL,
    created_at TIMESTAMP(0) WITHOUT TIME ZONE NULL,
    updated_at TIMESTAMP(0) WITHOUT TIME ZONE NULL,
    CONSTRAINT chatbot_messages_user_id_foreign
        FOREIGN KEY (user_id) REFERENCES public.users (id) ON DELETE CASCADE,
    CONSTRAINT chatbot_messages_role_check CHECK (role IN ('user', 'assistant'))
);

-- 11. Students directory (CRUD)
CREATE TABLE IF NOT EXISTS public.students (
    id BIGSERIAL PRIMARY KEY,
    name VARCHAR(255) NOT NULL,
    email VARCHAR(255) NOT NULL,
    course VARCHAR(100) NOT NULL,
    year_level SMALLINT NOT NULL DEFAULT 1,
    student_number VARCHAR(50) NULL,
    created_at TIMESTAMP(0) WITHOUT TIME ZONE NULL,
    updated_at TIMESTAMP(0) WITHOUT TIME ZONE NULL,
    CONSTRAINT students_email_unique UNIQUE (email),
    CONSTRAINT students_student_number_unique UNIQUE (student_number)
);

-- 12. Laravel migrations tracking table (keeps `php artisan migrate --force` idempotent)
CREATE TABLE IF NOT EXISTS public.migrations (
    id SERIAL PRIMARY KEY,
    migration VARCHAR(255) NOT NULL,
    batch INTEGER NOT NULL
);

INSERT INTO public.migrations (migration, batch)
SELECT v.migration, 1
FROM (
    VALUES
        ('0001_01_01_000000_create_users_table'),
        ('0001_01_01_000001_create_cache_table'),
        ('0001_01_01_000002_create_jobs_table'),
        ('2026_08_26_084250_create_personal_access_tokens_table'),
        ('2026_09_07_005523_add_campusconnect_fields_to_users_table'),
        ('2026_09_07_005524_create_announcements_table'),
        ('2026_09_07_005525_create_events_table'),
        ('2026_09_07_005526_create_event_rsvps_table'),
        ('2026_09_07_005527_create_schedules_table'),
        ('2026_09_07_005528_create_notifications_table'),
        ('2026_09_07_005529_create_chatbot_messages_table'),
        ('2026_10_29_013926_add_module_12_fields_to_events_table'),
        ('2026_10_29_013927_add_conversation_id_to_chatbot_messages_table'),
        ('2026_12_09_133622_create_students_table')
) AS v(migration)
WHERE NOT EXISTS (
    SELECT 1 FROM public.migrations m WHERE m.migration = v.migration
);

-- 13. Supabase security best practice: enable RLS on all public tables so
-- unauthenticated PostgREST (`anon` key) requests cannot read/modify tables
-- directly. The Laravel backend connects with the Supabase Postgres role
-- (`postgres`), which bypasses RLS safely over SSL.
ALTER TABLE public.users ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.password_reset_tokens ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.sessions ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.cache ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.cache_locks ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.jobs ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.job_batches ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.failed_jobs ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.personal_access_tokens ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.announcements ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.events ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.event_rsvps ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.schedules ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.notifications ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.chatbot_messages ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.students ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.migrations ENABLE ROW LEVEL SECURITY;

COMMIT;
