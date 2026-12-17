# CampusConnect Modules 12, 13, and 14

These notes describe what the Module 12–14 API (from `aacampusconnect-api`) and Flutter client (from `campus_connect`) add on top of Module 11. The current Laravel API now supports the same capabilities, using this project's schema and response helpers.

## Module 12 — Announcements and campus events

Students, faculty, and admins who are signed in can:

- Browse active campus announcements, including pinned items first
- Filter announcements by category or pinned-only (`?category=` / `?pinned=true`)
- Open a single announcement with the author name and role
- Browse events with organizer info, RSVP count, remaining seats, and full/free status
- Filter events by category, status, or free events (`?category=` / `?status=` / `?free=true`)
- RSVP to an event once, unless it is full or the registration deadline has passed

Admins can create, update, and delete announcements (priority, pin, expiry).

Faculty and admins can create, update, and delete events (date, time, capacity, free/paid, contact email, registration deadline).

## Module 13 — Class schedule and notifications

Signed-in students can:

- Load their current-semester weekly schedule grouped by day (Monday–Sunday)
- See a summary of unique subjects and total units
- Filter classes by day (`?day=Monday`)
- List only their own notifications, with an unread badge count
- Filter notifications by unread or type (`?unread=true` / `?type=info`)
- Open, mark as read, or delete a notification they own (other users' notifications return 404)

The Flutter app uses this for the Schedule and Notifications tabs, including the unread badge on the home navigation bar.

## Module 14 — Campus chatbot and admin accounts

Signed-in users can:

- Send a message to the **Campus** rule-based chatbot (`POST /api/v1/chatbot`)
- Get canned answers for enrollment, schedule, events, scholarships, library, Wi-Fi, and grades
- Receive follow-up suggestion chips
- Continue a thread with `conversation_id`
- Load their last 50 chatbot messages (`GET /api/v1/chatbot/history`)

Admins can create student, faculty, or admin accounts (`POST /api/v1/users`) without opening public registration to staff roles.

The Flutter app also updates the signed-in profile through `PUT /api/v1/auth/me` (name and student ID). `PUT /api/v1/auth/profile` still works.

## Mobile client (from `campus_connect`)

The Flutter app is the Module 12–14 student UI. It is not inside this Laravel repo. Point it at this API (`/api/v1`) and it can:

1. Log in / register / keep a token
2. Show announcements, events (with RSVP), weekly schedule, notifications, and profile
3. Sign out and clear the saved session

Chat history is available on the API even if the downloaded Flutter build does not yet include a chatbot screen.
