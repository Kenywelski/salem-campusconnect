<?php

namespace Database\Factories;

use App\Models\Schedule;
use App\Models\User;
use Illuminate\Database\Eloquent\Factories\Factory;

/**
 * @extends Factory<Schedule>
 */
class ScheduleFactory extends Factory
{
    /**
     * @return array<string, mixed>
     */
    public function definition(): array
    {
        return [
            'user_id' => User::factory(),
            'subject_code' => 'CS101',
            'subject_name' => 'Introduction to Computing',
            'instructor' => 'Prof. Maria Santos',
            'day' => 'Monday',
            'time_start' => '08:00:00',
            'time_end' => '09:30:00',
            'room' => 'IT-201',
            'units' => 3,
            'semester' => '1st',
            'school_year' => '2025-2026',
        ];
    }
}
