<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Http\Traits\ApiResponseTrait;
use App\Models\ChatbotMessage;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Str;

class ChatbotController extends Controller
{
    use ApiResponseTrait;

    public function chat(Request $request): JsonResponse
    {
        $validated = $request->validate([
            'message' => ['required', 'string', 'max:1000'],
            'conversation_id' => ['nullable', 'string', 'max:100'],
        ]);

        $conversationId = $validated['conversation_id'] ?? (string) Str::uuid();
        $reply = $this->ruleBasedResponse(Str::lower(trim($validated['message'])));

        ChatbotMessage::create([
            'user_id' => $request->user()->id,
            'role' => 'user',
            'message' => $validated['message'],
            'conversation_id' => $conversationId,
        ]);

        $assistantMessage = ChatbotMessage::create([
            'user_id' => $request->user()->id,
            'role' => 'assistant',
            'message' => $reply,
            'conversation_id' => $conversationId,
        ]);

        return $this->successResponse([
            'id' => $assistantMessage->id,
            'conversation_id' => $conversationId,
            'user_message' => $validated['message'],
            'bot_response' => $reply,
            'bot_name' => 'Campus',
            'response_at' => $assistantMessage->created_at?->toDateTimeString(),
            'powered_by' => 'Rule-based',
            'suggestions' => $this->suggestions(Str::lower($validated['message'])),
        ], 'Chatbot response generated.');
    }

    public function history(Request $request): JsonResponse
    {
        $messages = ChatbotMessage::query()
            ->whereBelongsTo($request->user())
            ->orderByDesc('created_at')
            ->orderByDesc('id')
            ->limit(50)
            ->get();

        return $this->successResponse($messages, 'Chat history retrieved.');
    }

    private function ruleBasedResponse(string $message): string
    {
        $rules = [
            ['keywords' => ['enroll', 'enrollment'], 'reply' => 'Enrollment for 1st Semester is open. Deadline: August 30. Visit portal.university.edu.'],
            ['keywords' => ['schedule', 'class', 'room'], 'reply' => 'View your class schedule in the Schedule tab of CampusConnect.'],
            ['keywords' => ['event', 'activity'], 'reply' => 'Upcoming events are in the Events section. RSVP directly from the app!'],
            ['keywords' => ['scholarship', 'financial aid'], 'reply' => 'Scholarship applications open until September 15. Submit to OSS Building B.'],
            ['keywords' => ['library', 'book'], 'reply' => 'Library hours: M-F 7AM-9PM, Sat 8AM-5PM. Borrow up to 3 books for 7 days.'],
            ['keywords' => ['wifi', 'internet'], 'reply' => 'Campus WiFi: UNIV-Student. IT Help Desk: Building C Room 101.'],
            ['keywords' => ['grade', 'gpa'], 'reply' => 'Grades in Student Portal. Midterm grades released 2 weeks after exams.'],
            ['keywords' => ['hello', 'hi', 'hey'], 'reply' => 'Hello! I am Campus. Ask me about enrollment, schedules, events, scholarships, library, WiFi, or grades!'],
        ];

        foreach ($rules as $rule) {
            foreach ($rule['keywords'] as $keyword) {
                if (str_contains($message, $keyword)) {
                    return $rule['reply'];
                }
            }
        }

        return 'I did not understand that. Ask me about enrollment, schedules, events, scholarships, library, WiFi, or grades.';
    }

    /**
     * @return list<string>
     */
    private function suggestions(string $message): array
    {
        if (str_contains($message, 'enroll')) {
            return ['Enrollment requirements?', 'Where is the Registrars Office?'];
        }

        if (str_contains($message, 'event')) {
            return ['How do I RSVP?', 'What events are this month?'];
        }

        return ['What events are happening?', 'When is enrollment?', 'How do I connect to WiFi?'];
    }
}
