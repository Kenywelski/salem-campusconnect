<?php

namespace Database\Factories;

use App\Models\Event;
use App\Models\User;
use Illuminate\Database\Eloquent\Factories\Factory;

/**
 * @extends Factory<Event>
 */
class EventFactory extends Factory
{
    /**
     * @return array<string, mixed>
     */
    public function definition(): array
    {
        return [
            'user_id' => User::factory(),
            'title' => fake()->sentence(4),
            'description' => fake()->paragraph(),
            'location' => 'Main Campus',
            'event_date' => now()->addDays(7)->toDateString(),
            'time_start' => '09:00:00',
            'time_end' => '12:00:00',
            'capacity' => 50,
            'category' => 'Academic',
            'status' => 'upcoming',
            'is_free' => true,
            'contact_email' => null,
            'registration_deadline' => null,
        ];
    }
}
