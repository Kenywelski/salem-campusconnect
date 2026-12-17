<?php

namespace Tests\Feature;

use App\Models\Student;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class StudentApiTest extends TestCase
{
    use RefreshDatabase;

    public function test_unauthenticated_requests_receive_401(): void
    {
        $this->getJson('/api/v1/students')
            ->assertUnauthorized();
    }

    public function test_students_and_staff_cannot_manage_students(): void
    {
        Sanctum::actingAs(User::factory()->create(['role' => 'student']));
        $this->getJson('/api/v1/students')->assertForbidden();

        Sanctum::actingAs(User::factory()->create(['role' => 'faculty']));
        $this->getJson('/api/v1/students')->assertForbidden();
    }

    public function test_index_searches_students_and_returns_pagination_metadata(): void
    {
        $student = Student::factory()->create([
            'name' => 'Jordan Santos',
            'course' => 'BSCS',
        ]);
        Student::factory()->create([
            'name' => 'Mika Reyes',
            'course' => 'BSIT',
        ]);
        Sanctum::actingAs(User::factory()->create(['role' => 'admin']));

        $this->getJson('/api/v1/students?search=BSCS&per_page=1')
            ->assertOk()
            ->assertJsonPath('success', true)
            ->assertJsonPath('data.0.id', $student->id)
            ->assertJsonPath('meta.total', 1)
            ->assertJsonPath('meta.per_page', 1)
            ->assertJsonPath('meta.last_page', 1);
    }

    public function test_index_caps_the_requested_page_size_at_fifty(): void
    {
        Sanctum::actingAs(User::factory()->create(['role' => 'admin']));

        $this->getJson('/api/v1/students?per_page=100')
            ->assertOk()
            ->assertJsonPath('meta.per_page', 50);
    }

    public function test_show_returns_the_requested_student(): void
    {
        $student = Student::factory()->create([
            'name' => 'Jordan Santos',
        ]);
        Sanctum::actingAs(User::factory()->create(['role' => 'admin']));

        $this->getJson("/api/v1/students/{$student->id}")
            ->assertOk()
            ->assertJsonPath('data.id', $student->id)
            ->assertJsonPath('data.name', 'Jordan Santos');
    }

    public function test_store_creates_a_student_and_returns_201(): void
    {
        Sanctum::actingAs(User::factory()->create(['role' => 'admin']));

        $this->postJson('/api/v1/students', [
            'name' => 'Jordan Santos',
            'email' => 'jordan@example.edu',
            'course' => 'BSCS',
            'year_level' => 2,
            'student_number' => '2026-00001',
        ])
            ->assertCreated()
            ->assertJsonPath('success', true)
            ->assertJsonPath('data.email', 'jordan@example.edu')
            ->assertJsonPath('data.year_level', 2);

        $this->assertDatabaseHas('students', [
            'email' => 'jordan@example.edu',
            'student_number' => '2026-00001',
        ]);
    }

    public function test_store_rejects_duplicate_student_email_and_number(): void
    {
        Student::factory()->create([
            'email' => 'existing@example.edu',
            'student_number' => '2026-00001',
        ]);
        Sanctum::actingAs(User::factory()->create(['role' => 'admin']));

        $this->postJson('/api/v1/students', [
            'name' => 'Another Student',
            'email' => 'existing@example.edu',
            'course' => 'BSIT',
            'year_level' => 1,
            'student_number' => '2026-00001',
        ])
            ->assertUnprocessable()
            ->assertJsonPath('errors.email.0', 'This email is already registered.')
            ->assertJsonPath('errors.student_number.0', 'This student number is already in use.');
    }

    public function test_store_rejects_a_year_level_outside_the_allowed_range(): void
    {
        Sanctum::actingAs(User::factory()->create(['role' => 'admin']));

        $this->postJson('/api/v1/students', [
            'name' => 'Jordan Santos',
            'email' => 'jordan@example.edu',
            'course' => 'BSCS',
            'year_level' => 6,
        ])
            ->assertUnprocessable()
            ->assertJsonValidationErrors(['year_level']);
    }

    public function test_update_allows_the_student_to_keep_its_own_unique_values(): void
    {
        $student = Student::factory()->create([
            'email' => 'jordan@example.edu',
            'student_number' => '2026-00001',
        ]);
        Sanctum::actingAs(User::factory()->create(['role' => 'admin']));

        $this->putJson("/api/v1/students/{$student->id}", [
            'name' => 'Jordan Updated',
            'email' => 'jordan@example.edu',
            'course' => 'BSCS',
            'year_level' => 3,
            'student_number' => '2026-00001',
        ])
            ->assertOk()
            ->assertJsonPath('data.name', 'Jordan Updated')
            ->assertJsonPath('data.year_level', 3);

        $this->assertDatabaseHas('students', [
            'id' => $student->id,
            'name' => 'Jordan Updated',
            'email' => 'jordan@example.edu',
        ]);
    }

    public function test_destroy_deletes_the_student(): void
    {
        $student = Student::factory()->create();
        Sanctum::actingAs(User::factory()->create(['role' => 'admin']));

        $this->deleteJson("/api/v1/students/{$student->id}")
            ->assertOk()
            ->assertJsonPath('success', true);

        $this->assertDatabaseMissing('students', [
            'id' => $student->id,
        ]);
    }
}
