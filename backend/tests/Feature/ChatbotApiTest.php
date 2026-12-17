<?php

namespace Tests\Feature;

use App\Models\ChatbotMessage;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class ChatbotApiTest extends TestCase
{
    use RefreshDatabase;

    public function test_chat_returns_a_rule_based_enrollment_reply(): void
    {
        $student = User::factory()->create();
        Sanctum::actingAs($student);

        $this->postJson('/api/v1/chatbot', [
            'message' => 'When is enrollment?',
        ])
            ->assertOk()
            ->assertJsonPath('data.bot_name', 'Campus')
            ->assertJsonPath(
                'data.bot_response',
                'Enrollment for 1st Semester is open. Deadline: August 30. Visit portal.university.edu.'
            );

        $this->assertDatabaseHas('chatbot_messages', [
            'user_id' => $student->id,
            'role' => 'user',
            'message' => 'When is enrollment?',
        ]);
        $this->assertDatabaseHas('chatbot_messages', [
            'user_id' => $student->id,
            'role' => 'assistant',
        ]);
    }

    public function test_chat_falls_back_when_the_message_is_unknown(): void
    {
        Sanctum::actingAs(User::factory()->create());

        $this->postJson('/api/v1/chatbot', [
            'message' => 'Tell me a joke',
        ])
            ->assertOk()
            ->assertJsonPath(
                'data.bot_response',
                'I did not understand that. Ask me about enrollment, schedules, events, scholarships, library, WiFi, or grades.'
            );
    }

    public function test_history_returns_only_the_authenticated_user_messages(): void
    {
        $student = User::factory()->create();
        ChatbotMessage::query()->create([
            'user_id' => $student->id,
            'role' => 'user',
            'message' => 'Hello',
            'conversation_id' => 'conv-1',
        ]);
        ChatbotMessage::query()->create([
            'user_id' => User::factory()->create()->id,
            'role' => 'user',
            'message' => 'Secret',
            'conversation_id' => 'conv-2',
        ]);
        Sanctum::actingAs($student);

        $this->getJson('/api/v1/chatbot/history')
            ->assertOk()
            ->assertJsonCount(1, 'data')
            ->assertJsonPath('data.0.message', 'Hello');
    }

    public function test_unauthenticated_request_returns_401(): void
    {
        $this->postJson('/api/v1/chatbot', [
            'message' => 'Hello',
        ])
            ->assertUnauthorized();
    }
}
