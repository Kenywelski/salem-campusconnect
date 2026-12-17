<?php

namespace Tests\Feature;

use App\Models\Announcement;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class AnnouncementApiTest extends TestCase
{
    use RefreshDatabase;

    public function test_index_returns_persisted_announcements(): void
    {
        $user = User::factory()->create();
        Announcement::factory()->create([
            'user_id' => $user->id,
            'title' => 'Enrollment for Second Semester Now Open',
        ]);

        Sanctum::actingAs($user);

        $this->getJson('/api/v1/announcements')
            ->assertOk()
            ->assertJsonPath('success', true)
            ->assertJsonPath('data.0.title', 'Enrollment for Second Semester Now Open');
    }

    public function test_store_persists_an_announcement(): void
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

        $this->assertDatabaseHas('announcements', [
            'title' => 'Library Hours Update',
            'user_id' => $admin->id,
        ]);
    }

    public function test_store_requires_a_title(): void
    {
        Sanctum::actingAs(User::factory()->create(['role' => 'admin']));

        $this->postJson('/api/v1/announcements', [
            'body' => 'Missing title',
            'category' => 'Academic',
        ])
            ->assertUnprocessable()
            ->assertJsonValidationErrors(['title']);
    }

    public function test_update_changes_the_database_record(): void
    {
        $admin = User::factory()->create(['role' => 'admin']);
        $announcement = Announcement::factory()->create(['user_id' => $admin->id]);
        Sanctum::actingAs($admin);

        $this->putJson("/api/v1/announcements/{$announcement->id}", [
            'title' => 'Updated Title',
        ])
            ->assertOk()
            ->assertJsonPath('data.title', 'Updated Title');

        $this->assertDatabaseHas('announcements', [
            'id' => $announcement->id,
            'title' => 'Updated Title',
        ]);
    }

    public function test_destroy_removes_the_database_record(): void
    {
        $admin = User::factory()->create(['role' => 'admin']);
        $announcement = Announcement::factory()->create(['user_id' => $admin->id]);
        Sanctum::actingAs($admin);

        $this->deleteJson("/api/v1/announcements/{$announcement->id}")
            ->assertOk();

        $this->assertDatabaseMissing('announcements', [
            'id' => $announcement->id,
        ]);
    }

    public function test_show_returns_not_found_for_missing_announcements(): void
    {
        Sanctum::actingAs(User::factory()->create());

        $this->getJson('/api/v1/announcements/99')
            ->assertNotFound()
            ->assertJsonPath('message', 'Announcement not found.');
    }
}
