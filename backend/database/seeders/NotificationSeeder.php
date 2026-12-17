<?php

namespace Database\Seeders;

use App\Models\Notification;
use App\Models\User;
use Illuminate\Database\Seeder;

class NotificationSeeder extends Seeder
{
    /**
     * Run the database seeds.
     */
    public function run(): void
    {
        $student = User::where('email', 'student@university.edu')->firstOrFail();

        Notification::firstOrCreate(
            [
                'user_id' => $student->id,
                'title' => 'Enrollment reminder',
            ],
            [
                'message' => 'Complete your second semester enrollment before the deadline.',
                'type' => 'warning',
                'is_read' => false,
                'action_url' => '/announcements/1',
            ]
        );

        Notification::firstOrCreate(
            [
                'user_id' => $student->id,
                'title' => 'IT Summit RSVP confirmed',
            ],
            [
                'message' => 'Your RSVP for IT Summit 2025 has been recorded.',
                'type' => 'success',
                'is_read' => false,
                'action_url' => '/events/1',
            ]
        );
    }
}
