<?php

namespace Tests\Feature;

use App\Models\Event;
use App\Models\EventRsvp;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class EventApiTest extends TestCase
{
    use RefreshDatabase;

    public function test_index_returns_flutter_event_fields(): void
    {
        $faculty = User::factory()->create(['role' => 'faculty']);
        Event::factory()->create([
            'user_id' => $faculty->id,
            'title' => 'IT Summit 2025',
            'category' => 'Academic',
            'is_free' => true,
        ]);
        Sanctum::actingAs(User::factory()->create());

        $this->getJson('/api/v1/events')
            ->assertOk()
            ->assertJsonPath('data.0.title', 'IT Summit 2025')
            ->assertJsonPath('data.0.is_free', true)
            ->assertJsonPath('data.0.rsvp_count', 0)
            ->assertJsonPath('data.0.organizer.role', 'faculty')
            ->assertJsonStructure(['data' => [['date', 'seats_available', 'is_full']]]);
    }

    public function test_index_filters_by_category(): void
    {
        $faculty = User::factory()->create(['role' => 'faculty']);
        Event::factory()->create([
            'user_id' => $faculty->id,
            'title' => 'Career Fair',
            'category' => 'Career',
        ]);
        Event::factory()->create([
            'user_id' => $faculty->id,
            'title' => 'Tech Talk',
            'category' => 'Academic',
        ]);
        Sanctum::actingAs(User::factory()->create());

        $this->getJson('/api/v1/events?category=Career')
            ->assertOk()
            ->assertJsonCount(1, 'data')
            ->assertJsonPath('data.0.title', 'Career Fair');
    }

    public function test_students_cannot_create_events(): void
    {
        Sanctum::actingAs(User::factory()->create(['role' => 'student']));

        $this->postJson('/api/v1/events', [
            'title' => 'Unauthorized Event',
            'description' => 'Students cannot create events.',
            'location' => 'Main Campus',
            'event_date' => now()->addDays(3)->toDateString(),
            'time_start' => '09:00',
            'category' => 'Academic',
        ])
            ->assertForbidden();
    }

    public function test_faculty_cannot_create_events(): void
    {
        Sanctum::actingAs(User::factory()->create(['role' => 'faculty']));

        $this->postJson('/api/v1/events', [
            'title' => 'Unauthorized Staff Event',
            'description' => 'Only admins can manage events.',
            'location' => 'Main Campus',
            'event_date' => now()->addDays(3)->toDateString(),
            'time_start' => '09:00',
            'category' => 'Academic',
        ])
            ->assertForbidden();
    }

    public function test_admin_can_create_an_event(): void
    {
        $admin = User::factory()->create(['role' => 'admin']);
        Sanctum::actingAs($admin);

        $this->postJson('/api/v1/events', [
            'title' => 'Flutter Workshop',
            'description' => 'Hands-on mobile workshop.',
            'location' => 'CS Lab 1',
            'event_date' => now()->addDays(7)->toDateString(),
            'time_start' => '09:00',
            'time_end' => '12:00',
            'capacity' => 35,
            'category' => 'Academic',
            'is_free' => true,
        ])
            ->assertCreated()
            ->assertJsonPath('data.title', 'Flutter Workshop')
            ->assertJsonPath('data.status', 'upcoming');

        $this->assertDatabaseHas('events', [
            'title' => 'Flutter Workshop',
            'user_id' => $admin->id,
            'is_free' => true,
        ]);
    }

    public function test_rsvp_is_rejected_after_registration_deadline(): void
    {
        $this->travelTo('2026-10-20 10:00:00');

        $event = Event::factory()->create([
            'registration_deadline' => '2026-10-10',
        ]);
        Sanctum::actingAs(User::factory()->create());

        $this->postJson("/api/v1/events/{$event->id}/rsvp")
            ->assertUnprocessable()
            ->assertJsonPath('message', 'Registration deadline has passed.');

        $this->assertDatabaseMissing('event_rsvps', [
            'event_id' => $event->id,
        ]);
    }

    public function test_rsvp_is_rejected_when_the_event_is_full(): void
    {
        $event = Event::factory()->create(['capacity' => 1]);
        EventRsvp::factory()->create([
            'event_id' => $event->id,
            'status' => 'confirmed',
        ]);
        Sanctum::actingAs(User::factory()->create());

        $this->postJson("/api/v1/events/{$event->id}/rsvp")
            ->assertStatus(409)
            ->assertJsonPath('message', 'Event fully booked.');
    }

    public function test_unauthenticated_request_returns_401(): void
    {
        $this->getJson('/api/v1/events')
            ->assertUnauthorized();
    }
}
