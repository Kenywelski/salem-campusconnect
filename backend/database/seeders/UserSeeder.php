<?php

namespace Database\Seeders;

use App\Models\User;
use Illuminate\Database\Seeder;

class UserSeeder extends Seeder
{
    /**
     * Run the database seeds.
     */
    public function run(): void
    {
        User::firstOrCreate(
            ['email' => 'student@university.edu'],
            [
                'name' => 'Ayah Miguel Gallardo',
                'password' => 'password123',
                'student_id' => '2021-00123',
                'role' => 'student',
            ]
        );

        User::firstOrCreate(
            ['email' => 'maria@university.edu'],
            [
                'name' => 'Maria Reyes',
                'password' => 'password123',
                'student_id' => '2021-00456',
                'role' => 'student',
            ]
        );

        User::firstOrCreate(
            ['email' => 'juan@university.edu'],
            [
                'name' => 'Juan Dela Cruz',
                'password' => 'password123',
                'student_id' => '2021-00789',
                'role' => 'student',
            ]
        );

        User::firstOrCreate(
            ['email' => 'msantos@university.edu'],
            [
                'name' => 'Prof. Maria Santos',
                'password' => 'faculty@2025',
                'student_id' => null,
                'role' => 'faculty',
            ]
        );

        User::firstOrCreate(
            ['email' => 'pedrofaculty@university.edu'],
            [
                'name' => 'Pedro dela cruz',
                'password' => 'faculty@2025',
                'student_id' => null,
                'role' => 'faculty',
            ]
        );

        User::firstOrCreate(
            ['email' => 'admin@university.edu'],
            [
                'name' => 'Campus Admin',
                'password' => 'admin@2025',
                'student_id' => null,
                'role' => 'admin',
            ]
        );
    }
}
