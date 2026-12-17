<?php

namespace Tests\Feature;

use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class AuthApiTest extends TestCase
{
    use RefreshDatabase;

    public function test_register_creates_a_student_and_returns_a_token(): void
    {
        $response = $this->postJson('/api/v1/auth/register', [
            'name' => 'Test Student',
            'email' => 'test@university.edu',
            'password' => 'SecurePass123!',
            'password_confirmation' => 'SecurePass123!',
            'student_id' => '2025-00001',
        ]);

        $response
            ->assertCreated()
            ->assertJsonPath('data.user.email', 'test@university.edu')
            ->assertJsonPath('data.user.role', 'student')
            ->assertJsonPath('data.token_type', 'Bearer')
            ->assertJsonMissingPath('data.user.password');

        $this->assertDatabaseHas('users', [
            'email' => 'test@university.edu',
            'role' => 'student',
        ]);
    }

    public function test_register_rejects_duplicate_emails(): void
    {
        User::factory()->create(['email' => 'test@university.edu']);

        $this->postJson('/api/v1/auth/register', [
            'name' => 'Another',
            'email' => 'test@university.edu',
            'password' => 'SecurePass123!',
            'password_confirmation' => 'SecurePass123!',
        ])
            ->assertUnprocessable()
            ->assertJsonValidationErrors(['email']);
    }

    public function test_login_returns_a_token_for_a_seeded_user(): void
    {
        User::factory()->create([
            'name' => 'Juan dela Cruz',
            'email' => 'student@university.edu',
            'password' => 'password123',
        ]);

        $response = $this->postJson('/api/v1/auth/login', [
            'email' => 'student@university.edu',
            'password' => 'password123',
        ]);

        $response
            ->assertOk()
            ->assertJsonPath('success', true)
            ->assertJsonPath('data.user.email', 'student@university.edu')
            ->assertJsonPath('data.token_type', 'Bearer')
            ->assertJsonStructure(['data' => ['token']]);
    }

    public function test_login_rejects_invalid_credentials_with_a_generic_message(): void
    {
        User::factory()->create([
            'email' => 'student@university.edu',
            'password' => 'password123',
        ]);

        $wrongPassword = $this->postJson('/api/v1/auth/login', [
            'email' => 'student@university.edu',
            'password' => 'wrong-password',
        ]);

        $unknownEmail = $this->postJson('/api/v1/auth/login', [
            'email' => 'nobody@university.edu',
            'password' => 'password123',
        ]);

        $wrongPassword->assertUnauthorized()->assertJsonPath('success', false);
        $unknownEmail->assertUnauthorized()->assertJsonPath('message', $wrongPassword->json('message'));
    }

    public function test_protected_routes_require_authentication(): void
    {
        $this->getJson('/api/v1/announcements')
            ->assertUnauthorized();
    }

    public function test_students_cannot_create_announcements(): void
    {
        Sanctum::actingAs(User::factory()->create(['role' => 'student']));

        $this->postJson('/api/v1/announcements', [
            'title' => 'Should Fail',
            'body' => 'Students cannot post campus-wide announcements.',
            'category' => 'Academic',
        ])
            ->assertForbidden()
            ->assertJsonPath('success', false);
    }

    public function test_admins_can_create_announcements(): void
    {
        $admin = User::factory()->create(['role' => 'admin']);
        Sanctum::actingAs($admin);

        $this->postJson('/api/v1/announcements', [
            'title' => 'Library Hours Update',
            'body' => 'The library will close at 6 PM this Friday.',
            'category' => 'Academic',
        ])
            ->assertCreated()
            ->assertJsonPath('data.title', 'Library Hours Update');
    }

    public function test_update_profile_accepts_put_auth_me(): void
    {
        $student = User::factory()->create([
            'name' => 'Old Name',
            'student_id' => '2021-00000',
        ]);
        Sanctum::actingAs($student);

        $this->putJson('/api/v1/auth/me', [
            'name' => 'Updated Student',
            'student_id' => '2021-00999',
        ])
            ->assertOk()
            ->assertJsonPath('data.name', 'Updated Student')
            ->assertJsonPath('data.student_id', '2021-00999');

        $this->assertDatabaseHas('users', [
            'id' => $student->id,
            'name' => 'Updated Student',
            'student_id' => '2021-00999',
        ]);
    }

    public function test_students_cannot_create_users(): void
    {
        Sanctum::actingAs(User::factory()->create(['role' => 'student']));

        $this->postJson('/api/v1/users', [
            'name' => 'New Faculty',
            'email' => 'faculty@university.edu',
            'password' => 'SecurePass123!',
            'password_confirmation' => 'SecurePass123!',
            'role' => 'faculty',
        ])
            ->assertForbidden();
    }

    public function test_admins_can_create_faculty_accounts(): void
    {
        Sanctum::actingAs(User::factory()->create(['role' => 'admin']));

        $this->postJson('/api/v1/users', [
            'name' => 'New Faculty',
            'email' => 'faculty@university.edu',
            'password' => 'SecurePass123!',
            'password_confirmation' => 'SecurePass123!',
            'role' => 'faculty',
        ])
            ->assertCreated()
            ->assertJsonPath('data.email', 'faculty@university.edu')
            ->assertJsonPath('data.role', 'faculty')
            ->assertJsonMissingPath('data.password');

        $this->assertDatabaseHas('users', [
            'email' => 'faculty@university.edu',
            'role' => 'faculty',
        ]);
    }
}
