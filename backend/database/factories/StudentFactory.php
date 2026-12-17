<?php

namespace Database\Factories;

use App\Models\Student;
use Illuminate\Database\Eloquent\Factories\Factory;

/**
 * @extends Factory<Student>
 */
class StudentFactory extends Factory
{
    /**
     * Define the model's default state.
     *
     * @return array<string, mixed>
     */
    public function definition(): array
    {
        return [
            'name' => fake()->name(),
            'email' => fake()->unique()->safeEmail(),
            'course' => fake()->randomElement(['BSCS', 'BSIT', 'BSEd']),
            'year_level' => fake()->numberBetween(1, 5),
            'student_number' => fake()->unique()->numerify('2026-#####'),
        ];
    }
}
