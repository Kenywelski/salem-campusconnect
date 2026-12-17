-- ============================================================================
-- CampusConnect — Supabase PostgreSQL Sample Seed Data
-- ============================================================================
-- Mirrors backend/database/seeders/* with real bcrypt password hashes:
--   Student accounts: student@university.edu / maria@university.edu / juan@university.edu
--     Password: password123
--   Faculty accounts: msantos@university.edu / pedrofaculty@university.edu
--     Password: faculty@2025
--   Admin account:    admin@university.edu
--     Password: admin@2025
--
-- Safe to run multiple times (idempotent).
-- ============================================================================

BEGIN;

-- 1. Seed Users
INSERT INTO public.users (name, email, password, student_id, role, created_at, updated_at)
VALUES
    ('Ayah Miguel Gallardo', 'student@university.edu', '$2y$12$bbVgQXMoGOf.b2yGXpThF.3aJi3xbdbF.71bl7DF8N7KCpiEU56Xq', '2021-00123', 'student', NOW(), NOW()),
    ('Maria Reyes',          'maria@university.edu',   '$2y$12$bbVgQXMoGOf.b2yGXpThF.3aJi3xbdbF.71bl7DF8N7KCpiEU56Xq', '2021-00456', 'student', NOW(), NOW()),
    ('Juan Dela Cruz',       'juan@university.edu',    '$2y$12$bbVgQXMoGOf.b2yGXpThF.3aJi3xbdbF.71bl7DF8N7KCpiEU56Xq', '2021-00789', 'student', NOW(), NOW()),
    ('Prof. Maria Santos',   'msantos@university.edu', '$2y$12$EqZSQzOhd4YSu7XaxjtwN.9hwZzClmB/KZuF9AL51AIJhwBynbg.2', NULL,         'faculty', NOW(), NOW()),
    ('Pedro dela cruz',      'pedrofaculty@university.edu', '$2y$12$EqZSQzOhd4YSu7XaxjtwN.9hwZzClmB/KZuF9AL51AIJhwBynbg.2', NULL,    'faculty', NOW(), NOW()),
    ('Campus Admin',         'admin@university.edu',   '$2y$12$7NIvAD49b2zgsem4BuFb6OW64Ox0gedS6lQymZTZKp1j2CQ.GRwxa', NULL,         'admin',   NOW(), NOW())
ON CONFLICT (email) DO NOTHING;

-- 2. Seed Announcements
INSERT INTO public.announcements (user_id, title, body, category, priority, is_pinned, created_at, updated_at)
SELECT u.id, v.title, v.body, v.category, v.priority, v.is_pinned, NOW(), NOW()
FROM (
    VALUES
        ('admin@university.edu',   'Enrollment for Second Semester Now Open', 'Students may now enroll for the second semester via the student portal.',           'Academic',    'high',   TRUE),
        ('admin@university.edu',   'Campus WiFi Maintenance',                 'The campus WiFi will be unavailable from 12 AM to 4 AM on August 10.',              'IT Services', 'medium', FALSE),
        ('msantos@university.edu', 'Foundation Week Activities',              'Join us for a week of exciting activities celebrating our university foundation.',   'Events',      'low',    FALSE)
) AS v(author_email, title, body, category, priority, is_pinned)
JOIN public.users u ON u.email = v.author_email
WHERE NOT EXISTS (
    SELECT 1 FROM public.announcements a WHERE a.title = v.title
);

-- 3. Seed Events
INSERT INTO public.events (user_id, title, description, location, event_date, time_start, time_end, capacity, category, status, is_free, created_at, updated_at)
SELECT u.id, v.title, v.description, v.location, v.event_date::DATE, v.time_start::TIME, v.time_end::TIME, v.capacity, v.category, v.status, v.is_free, NOW(), NOW()
FROM (
    VALUES
        ('msantos@university.edu', 'IT Summit 2025', 'A campus-wide summit on emerging IT careers and research.',         'University Auditorium', '2025-09-20', '08:00:00', '17:00:00', 120, 'Academic', 'upcoming', TRUE),
        ('msantos@university.edu', 'Job Fair',       'Meet partner companies hiring interns and fresh graduates.',        'Covered Court',         '2025-10-05', '08:00:00', '17:00:00', 300, 'Career',   'upcoming', TRUE)
) AS v(organizer_email, title, description, location, event_date, time_start, time_end, capacity, category, status, is_free)
JOIN public.users u ON u.email = v.organizer_email
WHERE NOT EXISTS (
    SELECT 1 FROM public.events e WHERE e.title = v.title
);

-- 4. Seed Schedules for student@university.edu
INSERT INTO public.schedules (user_id, subject_code, subject_name, instructor, day, time_start, time_end, room, units, semester, school_year, created_at, updated_at)
SELECT u.id, v.subject_code, v.subject_name, v.instructor, v.day, v.time_start::TIME, v.time_end::TIME, v.room, v.units, '1st', '2025-2026', NOW(), NOW()
FROM (
    VALUES
        ('CS101', 'Introduction to Computing', 'Prof. Maria Santos', 'Monday',    '08:00:00', '09:30:00', 'IT-201',  3),
        ('CS201', 'Data Structures',           'Prof. Maria Santos', 'Wednesday', '10:00:00', '11:30:00', 'IT-305',  3),
        ('GE103', 'Understanding the Self',    'Prof. Ana Cruz',     'Friday',    '13:00:00', '14:30:00', 'CAS-102', 3)
) AS v(subject_code, subject_name, instructor, day, time_start, time_end, room, units)
JOIN public.users u ON u.email = 'student@university.edu'
WHERE NOT EXISTS (
    SELECT 1 FROM public.schedules s
    WHERE s.user_id = u.id AND s.subject_code = v.subject_code AND s.day = v.day
);

-- 5. Seed Notifications for student@university.edu
INSERT INTO public.notifications (user_id, title, message, type, is_read, action_url, created_at, updated_at)
SELECT u.id, v.title, v.message, v.type, FALSE, v.action_url, NOW(), NOW()
FROM (
    VALUES
        ('Enrollment reminder',       'Complete your second semester enrollment before the deadline.', 'warning', '/announcements/1'),
        ('IT Summit RSVP confirmed',  'Your RSVP for IT Summit 2025 has been recorded.',               'success', '/events/1')
) AS v(title, message, type, action_url)
JOIN public.users u ON u.email = 'student@university.edu'
WHERE NOT EXISTS (
    SELECT 1 FROM public.notifications n WHERE n.user_id = u.id AND n.title = v.title
);

-- 6. Seed Chatbot Welcome Thread for student@university.edu
INSERT INTO public.chatbot_messages (user_id, role, message, conversation_id, created_at, updated_at)
SELECT u.id, v.role, v.message, 'seed-welcome', NOW(), NOW()
FROM (
    VALUES
        ('user',      'When is enrollment?'),
        ('assistant', 'Enrollment for 1st Semester is open. Deadline: August 30. Visit portal.university.edu.')
) AS v(role, message)
JOIN public.users u ON u.email = 'student@university.edu'
WHERE NOT EXISTS (
    SELECT 1 FROM public.chatbot_messages cm
    WHERE cm.user_id = u.id AND cm.conversation_id = 'seed-welcome' AND cm.role = v.role AND cm.message = v.message
);

-- 7. Seed Sample Students Directory Records
INSERT INTO public.students (name, email, course, year_level, student_number, created_at, updated_at)
VALUES
    ('Ayah Miguel Gallardo', 'student@university.edu', 'BSCS', 3, '2021-00123', NOW(), NOW()),
    ('Maria Reyes',          'maria@university.edu',   'BSIT', 2, '2021-00456', NOW(), NOW()),
    ('Juan Dela Cruz',       'juan@university.edu',    'BSIS', 1, '2021-00789', NOW(), NOW())
ON CONFLICT (email) DO NOTHING;

COMMIT;
