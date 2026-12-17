<?php

namespace Tests\Feature;

use App\Models\ChatbotMessage;
use App\Models\Student;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class SupabaseAndRailwayCompatTest extends TestCase
{
    use RefreshDatabase;

    public function test_health_and_db_health_endpoints_return_ok(): void
    {
        $this->getJson('/api/v1/health')
            ->assertOk()
            ->assertJsonPath('success', true)
            ->assertJsonStructure(['success', 'message', 'version', 'database', 'timestamp']);

        $this->getJson('/api/v1/health/db')
            ->assertOk()
            ->assertJsonPath('success', true)
            ->assertJsonStructure(['success', 'message', 'driver', 'timestamp']);
    }

    public function test_student_search_is_case_insensitive_for_postgresql_compatibility(): void
    {
        $student = Student::factory()->create([
            'name' => 'Jordan Santos',
            'email' => 'Jordan.Santos@University.edu',
            'course' => 'BSCS',
            'student_number' => '2026-AB12',
        ]);
        Sanctum::actingAs(User::factory()->create(['role' => 'admin']));

        $this->getJson('/api/v1/students?search=bscs')
            ->assertOk()
            ->assertJsonPath('data.0.id', $student->id);

        $this->getJson('/api/v1/students?search=jordan')
            ->assertOk()
            ->assertJsonPath('data.0.id', $student->id);

        $this->getJson('/api/v1/students?search=ab12')
            ->assertOk()
            ->assertJsonPath('data.0.id', $student->id);
    }

    public function test_chatbot_persists_conversation_id(): void
    {
        $student = User::factory()->create();
        Sanctum::actingAs($student);

        $response = $this->postJson('/api/v1/chatbot', [
            'message' => 'When is enrollment?',
            'conversation_id' => 'thread-supabase-1',
        ]);

        $response
            ->assertOk()
            ->assertJsonPath('data.conversation_id', 'thread-supabase-1');

        $this->assertDatabaseHas('chatbot_messages', [
            'user_id' => $student->id,
            'role' => 'user',
            'conversation_id' => 'thread-supabase-1',
        ]);
        $this->assertDatabaseHas('chatbot_messages', [
            'user_id' => $student->id,
            'role' => 'assistant',
            'conversation_id' => 'thread-supabase-1',
        ]);
        $this->assertSame(
            2,
            ChatbotMessage::where('conversation_id', 'thread-supabase-1')->count()
        );
    }
}
