<?php

namespace Database\Seeders;

use App\Models\Announcement;
use App\Models\User;
use Illuminate\Database\Seeder;

class AnnouncementSeeder extends Seeder
{
    /**
     * Run the database seeds.
     */
    public function run(): void
    {
        $faculty = User::where('email', 'msantos@university.edu')->firstOrFail();
        $admin = User::where('email', 'admin@university.edu')->firstOrFail();

        Announcement::firstOrCreate(
            ['title' => 'Enrollment for Second Semester Now Open'],
            [
                'user_id' => $admin->id,
                'body' => 'Students may now enroll for the second semester via the student portal.',
                'category' => 'Academic',
                'priority' => 'high',
                'is_pinned' => true,
            ]
        );

        Announcement::firstOrCreate(
            ['title' => 'Campus WiFi Maintenance'],
            [
                'user_id' => $admin->id,
                'body' => 'The campus WiFi will be unavailable from 12 AM to 4 AM on August 10.',
                'category' => 'IT Services',
                'priority' => 'medium',
                'is_pinned' => false,
            ]
        );

        Announcement::firstOrCreate(
            ['title' => 'Foundation Week Activities'],
            [
                'user_id' => $faculty->id,
                'body' => 'Join us for a week of exciting activities celebrating our university foundation.',
                'category' => 'Events',
                'priority' => 'low',
                'is_pinned' => false,
            ]
        );
    }
}
