<?php

namespace Database\Seeders;

use App\Models\Event;
use App\Models\User;
use Illuminate\Database\Seeder;

class EventSeeder extends Seeder
{
    /**
     * Run the database seeds.
     */
    public function run(): void
    {
        $faculty = User::where('email', 'msantos@university.edu')->firstOrFail();

        Event::firstOrCreate(
            ['title' => 'IT Summit 2025'],
            [
                'user_id' => $faculty->id,
                'description' => 'A campus-wide summit on emerging IT careers and research.',
                'location' => 'University Auditorium',
                'event_date' => '2025-09-20',
                'time_start' => '08:00:00',
                'time_end' => '17:00:00',
                'capacity' => 120,
                'category' => 'Academic',
                'status' => 'upcoming',
                'is_free' => true,
            ]
        );

        Event::firstOrCreate(
            ['title' => 'Job Fair'],
            [
                'user_id' => $faculty->id,
                'description' => 'Meet partner companies hiring interns and fresh graduates.',
                'location' => 'Covered Court',
                'event_date' => '2025-10-05',
                'time_start' => '08:00:00',
                'time_end' => '17:00:00',
                'capacity' => 300,
                'category' => 'Career',
                'status' => 'upcoming',
                'is_free' => true,
            ]
        );
    }
}
