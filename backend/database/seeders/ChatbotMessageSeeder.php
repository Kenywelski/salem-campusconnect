<?php

namespace Database\Seeders;

use App\Models\ChatbotMessage;
use App\Models\User;
use Illuminate\Database\Seeder;

class ChatbotMessageSeeder extends Seeder
{
    /**
     * Run the database seeds.
     */
    public function run(): void
    {
        $student = User::where('email', 'student@university.edu')->firstOrFail();
        $conversationId = 'seed-welcome';

        ChatbotMessage::firstOrCreate(
            [
                'user_id' => $student->id,
                'conversation_id' => $conversationId,
                'role' => 'user',
                'message' => 'When is enrollment?',
            ]
        );

        ChatbotMessage::firstOrCreate(
            [
                'user_id' => $student->id,
                'conversation_id' => $conversationId,
                'role' => 'assistant',
                'message' => 'Enrollment for 1st Semester is open. Deadline: August 30. Visit portal.university.edu.',
            ]
        );
    }
}
