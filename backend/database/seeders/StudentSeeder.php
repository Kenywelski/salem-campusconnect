<?php

namespace Database\Seeders;

use App\Models\Student;
use Illuminate\Database\Seeder;

class StudentSeeder extends Seeder
{
    /**
     * Run the database seeds.
     */
    public function run(): void
    {
        $students = [
            [
                'name' => 'Ayah Miguel Gallardo',
                'email' => 'student@university.edu',
                'course' => 'BSCS',
                'year_level' => 3,
                'student_number' => '2021-00123',
            ],
            [
                'name' => 'Maria Reyes',
                'email' => 'maria@university.edu',
                'course' => 'BSIT',
                'year_level' => 2,
                'student_number' => '2021-00456',
            ],
            [
                'name' => 'Juan Dela Cruz',
                'email' => 'juan@university.edu',
                'course' => 'BSIS',
                'year_level' => 1,
                'student_number' => '2021-00789',
            ],
        ];

        foreach ($students as $student) {
            Student::firstOrCreate(
                ['email' => $student['email']],
                $student
            );
        }
    }
}
