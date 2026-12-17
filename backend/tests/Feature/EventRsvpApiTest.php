<?php

namespace Tests\Feature;

use App\Models\Event;
use App\Models\EventRsvp;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class EventRsvpApiTest extends TestCase
{
    use RefreshDatabase;

    public function test_rsvp_creates_a_database_row(): void
    {
        $student = User::factory()->create();
        $event = Event::factory()->create();
        Sanctum::actingAs($student);

        $this->postJson("/api/v1/events/{$event->id}/rsvp")
            ->assertCreated()
            ->assertJsonPath('success', true);

        $this->assertDatabaseHas('event_rsvps', [
            'user_id' => $student->id,
            'event_id' => $event->id,
            'status' => 'confirmed',
        ]);
    }

    public function test_duplicate_rsvp_is_rejected(): void
    {
        $student = User::factory()->create();
        $event = Event::factory()->create();
        EventRsvp::factory()->create([
            'user_id' => $student->id,
            'event_id' => $event->id,
        ]);
        Sanctum::actingAs($student);

        $this->postJson("/api/v1/events/{$event->id}/rsvp")
            ->assertStatus(409)
            ->assertJsonPath('message', 'Already RSVPed.');
    }
}
