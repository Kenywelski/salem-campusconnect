<?php

namespace Tests\Feature;

use App\Models\Announcement;
use App\Models\Schedule;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class AdminCrudApiTest extends TestCase
{
    use RefreshDatabase;

    public function test_admin_can_list_search_update_and_delete_users(): void
    {
        $admin = User::factory()->create(['role' => 'admin', 'name' => 'Root Admin']);
        $student = User::factory()->create([
            'role' => 'student',
            'name' => 'Ayah Gallardo',
            'email' => 'ayah@university.edu',
            'student_id' => '2025-10001',
        ]);
        Sanctum::actingAs($admin);

        $this->getJson('/api/v1/users?role=student&search=ayah')
            ->assertOk()
            ->assertJsonCount(1, 'data')
            ->assertJsonPath('data.0.id', $student->id);

        $this->putJson("/api/v1/users/{$student->id}", [
            'name' => 'Ayah Updated',
            'role' => 'faculty',
            'student_id' => null,
        ])
            ->assertOk()
            ->assertJsonPath('data.name', 'Ayah Updated')
            ->assertJsonPath('data.role', 'faculty');

        $this->assertDatabaseHas('users', [
            'id' => $student->id,
            'name' => 'Ayah Updated',
            'role' => 'faculty',
        ]);

        $this->deleteJson("/api/v1/users/{$student->id}")
            ->assertOk()
            ->assertJsonPath('success', true);

        $this->assertDatabaseMissing('users', ['id' => $student->id]);
    }

    public function test_admin_cannot_delete_or_demote_own_account(): void
    {
        $admin = User::factory()->create(['role' => 'admin']);
        Sanctum::actingAs($admin);

        $this->putJson("/api/v1/users/{$admin->id}", ['role' => 'student'])
            ->assertUnprocessable();

        $this->deleteJson("/api/v1/users/{$admin->id}")
            ->assertUnprocessable();

        $this->assertDatabaseHas('users', ['id' => $admin->id, 'role' => 'admin']);
    }

    public function test_students_cannot_manage_users_students_announcements_events_or_schedules(): void
    {
        $student = User::factory()->create(['role' => 'student']);
        Sanctum::actingAs($student);

        $this->getJson('/api/v1/users')->assertForbidden();
        $this->getJson('/api/v1/students')->assertForbidden();
        $this->getJson('/api/v1/admin/schedules')->assertForbidden();
        $this->getJson('/api/v1/schedules/users')->assertForbidden();
        $this->postJson('/api/v1/schedules', [])->assertForbidden();
        $this->postJson('/api/v1/announcements', [])->assertForbidden();
        $this->postJson('/api/v1/events', [])->assertForbidden();
    }

    public function test_staff_can_crud_only_announcements_and_schedules(): void
    {
        $staff = User::factory()->create(['role' => 'faculty']);
        $student = User::factory()->create(['role' => 'student']);
        Sanctum::actingAs($staff);

        // Staff CANNOT manage users, students, or events
        $this->getJson('/api/v1/users')->assertForbidden();
        $this->getJson('/api/v1/students')->assertForbidden();
        $this->postJson('/api/v1/events', [
            'title' => 'Blocked Event',
            'description' => 'Staff cannot create events',
            'location' => 'Hall',
            'event_date' => now()->addDays(5)->toDateString(),
            'time_start' => '09:00',
            'category' => 'Academic',
        ])->assertForbidden();

        // Staff CAN CRUD announcements
        $createdAnn = $this->postJson('/api/v1/announcements', [
            'title' => 'Staff Notice',
            'body' => 'Class moved to room 302.',
            'category' => 'Academic',
        ])->assertCreated();

        $annId = $createdAnn->json('data.id');
        $this->putJson("/api/v1/announcements/{$annId}", ['title' => 'Staff Notice Updated'])
            ->assertOk()
            ->assertJsonPath('data.title', 'Staff Notice Updated');
        $this->deleteJson("/api/v1/announcements/{$annId}")->assertOk();
        $this->assertDatabaseMissing('announcements', ['id' => $annId]);

        // Staff CAN CRUD class schedules & read schedule users list
        $this->getJson('/api/v1/schedules/users')->assertOk();
        $createdSched = $this->postJson('/api/v1/schedules', [
            'user_id' => $student->id,
            'subject_code' => 'CS301',
            'subject_name' => 'Software Engineering',
            'instructor' => 'Prof. Santos',
            'day' => 'Tuesday',
            'time_start' => '09:00',
            'time_end' => '10:30',
            'room' => 'IT-401',
            'units' => 3,
        ])->assertCreated();

        $scheduleId = $createdSched->json('data.id');
        $this->getJson("/api/v1/admin/schedules?user_id={$student->id}")
            ->assertOk()
            ->assertJsonCount(1, 'data');
        $this->putJson("/api/v1/schedules/{$scheduleId}", ['room' => 'IT-405'])
            ->assertOk()
            ->assertJsonPath('data.room', 'IT-405');
        $this->deleteJson("/api/v1/schedules/{$scheduleId}")->assertOk();
        $this->assertSame(0, Schedule::where('id', $scheduleId)->count());
        $this->assertSame(0, Announcement::where('id', $annId)->count());
    }

    public function test_admin_can_crud_class_schedules(): void
    {
        $admin = User::factory()->create(['role' => 'admin']);
        $student = User::factory()->create(['role' => 'student']);
        Sanctum::actingAs($admin);

        $created = $this->postJson('/api/v1/schedules', [
            'user_id' => $student->id,
            'subject_code' => 'CS301',
            'subject_name' => 'Software Engineering',
            'instructor' => 'Prof. Santos',
            'day' => 'Tuesday',
            'time_start' => '09:00',
            'time_end' => '10:30',
            'room' => 'IT-401',
            'units' => 3,
        ])
            ->assertCreated()
            ->assertJsonPath('data.subject_code', 'CS301')
            ->assertJsonPath('data.user.id', $student->id);

        $scheduleId = $created->json('data.id');

        $this->getJson("/api/v1/admin/schedules?user_id={$student->id}")
            ->assertOk()
            ->assertJsonCount(1, 'data');

        $this->putJson("/api/v1/schedules/{$scheduleId}", [
            'room' => 'IT-405',
            'units' => 4,
        ])
            ->assertOk()
            ->assertJsonPath('data.room', 'IT-405')
            ->assertJsonPath('data.units', 4);

        $this->deleteJson("/api/v1/schedules/{$scheduleId}")
            ->assertOk();

        $this->assertDatabaseMissing('schedules', ['id' => $scheduleId]);
        $this->assertSame(0, Schedule::where('id', $scheduleId)->count());
    }
}
