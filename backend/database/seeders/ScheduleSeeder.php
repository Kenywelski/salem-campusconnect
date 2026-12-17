<?php

namespace Database\Seeders;

use App\Models\Schedule;
use App\Models\User;
use Illuminate\Database\Seeder;

class ScheduleSeeder extends Seeder
{
    /**
     * Run the database seeds.
     */
    public function run(): void
    {
        $student = User::where('email', 'student@university.edu')->firstOrFail();

        $classes = [
            [
                'subject_code' => 'CS101',
                'subject_name' => 'Introduction to Computing',
                'instructor' => 'Prof. Maria Santos',
                'day' => 'Monday',
                'time_start' => '08:00:00',
                'time_end' => '09:30:00',
                'room' => 'IT-201',
            ],
            [
                'subject_code' => 'CS201',
                'subject_name' => 'Data Structures',
                'instructor' => 'Prof. Maria Santos',
                'day' => 'Wednesday',
                'time_start' => '10:00:00',
                'time_end' => '11:30:00',
                'room' => 'IT-305',
            ],
            [
                'subject_code' => 'GE103',
                'subject_name' => 'Understanding the Self',
                'instructor' => 'Prof. Ana Cruz',
                'day' => 'Friday',
                'time_start' => '13:00:00',
                'time_end' => '14:30:00',
                'room' => 'CAS-102',
            ],
        ];

        foreach ($classes as $class) {
            Schedule::firstOrCreate(
                [
                    'user_id' => $student->id,
                    'subject_code' => $class['subject_code'],
                    'day' => $class['day'],
                ],
                array_merge($class, [
                    'user_id' => $student->id,
                    'units' => 3,
                    'semester' => '1st',
                    'school_year' => '2025-2026',
                ])
            );
        }
    }
}
