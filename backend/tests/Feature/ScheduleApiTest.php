<?php

namespace Tests\Feature;

use App\Models\Schedule;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class ScheduleApiTest extends TestCase
{
    use RefreshDatabase;

    public function test_index_returns_a_weekly_schedule_for_the_authenticated_student(): void
    {
        $student = User::factory()->create([
            'name' => 'Ayah Miguel Gallardo',
            'student_id' => '2021-00123',
        ]);
        Schedule::factory()->create([
            'user_id' => $student->id,
            'subject_code' => 'CS101',
            'day' => 'Monday',
            'units' => 3,
        ]);
        Schedule::factory()->create([
            'user_id' => User::factory(),
            'subject_code' => 'CS999',
            'day' => 'Tuesday',
        ]);
        Sanctum::actingAs($student);

        $this->getJson('/api/v1/schedules')
            ->assertOk()
            ->assertJsonPath('data.student.student_id', '2021-00123')
            ->assertJsonPath('data.summary.total_subjects', 1)
            ->assertJsonPath('data.summary.total_units', 3)
            ->assertJsonPath('data.weekly_schedule.0.day', 'Monday')
            ->assertJsonPath('data.weekly_schedule.0.classes.0.subject_code', 'CS101')
            ->assertJsonPath('data.weekly_schedule.1.classes', []);
    }

    public function test_index_filters_by_day(): void
    {
        $student = User::factory()->create();
        Schedule::factory()->create([
            'user_id' => $student->id,
            'day' => 'Monday',
            'subject_code' => 'CS101',
        ]);
        Schedule::factory()->create([
            'user_id' => $student->id,
            'day' => 'Wednesday',
            'subject_code' => 'CS201',
        ]);
        Sanctum::actingAs($student);

        $this->getJson('/api/v1/schedules?day=monday')
            ->assertOk()
            ->assertJsonPath('data.weekly_schedule.0.classes.0.subject_code', 'CS101')
            ->assertJsonPath('data.weekly_schedule.2.classes', []);
    }

    public function test_unauthenticated_request_returns_401(): void
    {
        $this->getJson('/api/v1/schedules')
            ->assertUnauthorized();
    }
}
