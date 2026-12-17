<?php

namespace Tests\Feature;

use App\Models\Notification;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class NotificationApiTest extends TestCase
{
    use RefreshDatabase;

    public function test_marking_a_notification_read_updates_the_database(): void
    {
        $student = User::factory()->create();
        $notification = Notification::factory()->create([
            'user_id' => $student->id,
            'is_read' => false,
            'read_at' => null,
        ]);
        Sanctum::actingAs($student);

        $this->patchJson("/api/v1/notifications/{$notification->id}/read")
            ->assertOk()
            ->assertJsonPath('data.is_read', true);

        $this->assertDatabaseHas('notifications', [
            'id' => $notification->id,
            'is_read' => true,
        ]);
    }

    public function test_index_returns_unread_count_and_only_own_notifications(): void
    {
        $student = User::factory()->create();
        Notification::factory()->create([
            'user_id' => $student->id,
            'title' => 'Enrollment reminder',
            'is_read' => false,
        ]);
        Notification::factory()->create([
            'user_id' => User::factory(),
            'title' => 'Other student notice',
        ]);
        Sanctum::actingAs($student);

        $this->getJson('/api/v1/notifications')
            ->assertOk()
            ->assertJsonPath('data.unread_count', 1)
            ->assertJsonCount(1, 'data.notifications')
            ->assertJsonPath('data.notifications.0.title', 'Enrollment reminder');
    }

    public function test_show_returns_404_for_another_users_notification(): void
    {
        $notification = Notification::factory()->create();
        Sanctum::actingAs(User::factory()->create());

        $this->getJson("/api/v1/notifications/{$notification->id}")
            ->assertNotFound()
            ->assertJsonPath('message', 'Notification not found.');
    }
}
