<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Http\Traits\ApiResponseTrait;
use App\Models\Schedule;
use App\Models\User;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class ScheduleController extends Controller
{
    use ApiResponseTrait;

    public function index(Request $request): JsonResponse
    {
        $user = $request->user();
        $query = Schedule::query()
            ->whereBelongsTo($user)
            ->currentSemester();

        if ($request->filled('day')) {
            $query->forDay(ucfirst(strtolower($request->string('day')->toString())));
        }

        $schedules = $query
            ->orderByRaw("CASE day WHEN 'Monday' THEN 1 WHEN 'Tuesday' THEN 2 WHEN 'Wednesday' THEN 3 WHEN 'Thursday' THEN 4 WHEN 'Friday' THEN 5 WHEN 'Saturday' THEN 6 WHEN 'Sunday' THEN 7 ELSE 8 END")
            ->orderBy('time_start')
            ->orderBy('id')
            ->get();

        $grouped = $schedules->groupBy('day');
        $days = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];

        $weeklySchedule = collect($days)->map(fn (string $day): array => [
            'day' => $day,
            'classes' => $grouped->get($day, collect())->values(),
        ]);

        $uniqueSubjects = $schedules->unique('subject_code');

        return $this->successResponse([
            'student' => [
                'id' => $user->id,
                'name' => $user->name,
                'student_id' => $user->student_id,
            ],
            'weekly_schedule' => $weeklySchedule,
            'summary' => [
                'total_subjects' => $uniqueSubjects->count(),
                'total_units' => $uniqueSubjects->sum('units'),
                'school_year' => '2025-2026',
                'semester' => '1st',
            ],
        ], 'Schedule retrieved successfully.');
    }

    public function adminIndex(Request $request): JsonResponse
    {
        $query = Schedule::query()
            ->with('user:id,name,email,student_id,role');

        if ($request->filled('user_id')) {
            $query->where('user_id', (int) $request->query('user_id'));
        }

        if ($request->filled('day')) {
            $query->forDay(ucfirst(strtolower($request->string('day')->toString())));
        }

        $schedules = $query
            ->orderBy('user_id')
            ->orderByRaw("CASE day WHEN 'Monday' THEN 1 WHEN 'Tuesday' THEN 2 WHEN 'Wednesday' THEN 3 WHEN 'Thursday' THEN 4 WHEN 'Friday' THEN 5 WHEN 'Saturday' THEN 6 WHEN 'Sunday' THEN 7 ELSE 8 END")
            ->orderBy('time_start')
            ->orderBy('id')
            ->get();

        return $this->successResponse($schedules, 'All schedules retrieved successfully.');
    }

    public function scheduleUsers(): JsonResponse
    {
        $users = User::query()
            ->select(['id', 'name', 'email', 'student_id', 'role'])
            ->orderBy('name')
            ->orderBy('id')
            ->get();

        return $this->successResponse($users, 'Schedule users retrieved successfully.');
    }

    public function store(Request $request): JsonResponse
    {
        $validated = $request->validate([
            'user_id' => ['required', 'integer', 'exists:users,id'],
            'subject_code' => ['required', 'string', 'max:20'],
            'subject_name' => ['required', 'string', 'max:255'],
            'instructor' => ['required', 'string', 'max:255'],
            'day' => ['required', 'string', 'in:Monday,Tuesday,Wednesday,Thursday,Friday,Saturday,Sunday'],
            'time_start' => ['required', 'regex:/^\d{2}:\d{2}(:\d{2})?$/'],
            'time_end' => ['required', 'regex:/^\d{2}:\d{2}(:\d{2})?$/'],
            'room' => ['required', 'string', 'max:50'],
            'units' => ['nullable', 'integer', 'min:1', 'max:12'],
            'semester' => ['nullable', 'string', 'max:20'],
            'school_year' => ['nullable', 'string', 'max:20'],
        ]);

        $schedule = Schedule::create([
            'user_id' => $validated['user_id'],
            'subject_code' => $validated['subject_code'],
            'subject_name' => $validated['subject_name'],
            'instructor' => $validated['instructor'],
            'day' => $validated['day'],
            'time_start' => $this->normalizeTime($validated['time_start']),
            'time_end' => $this->normalizeTime($validated['time_end']),
            'room' => $validated['room'],
            'units' => $validated['units'] ?? 3,
            'semester' => $validated['semester'] ?? '1st',
            'school_year' => $validated['school_year'] ?? '2025-2026',
        ]);

        return $this->createdResponse(
            $schedule->load('user:id,name,email,student_id,role'),
            'Schedule created successfully.'
        );
    }

    public function update(Request $request, string $id): JsonResponse
    {
        $schedule = Schedule::find($id);

        if (! $schedule) {
            return $this->notFoundResponse('Schedule');
        }

        $validated = $request->validate([
            'user_id' => ['sometimes', 'integer', 'exists:users,id'],
            'subject_code' => ['sometimes', 'string', 'max:20'],
            'subject_name' => ['sometimes', 'string', 'max:255'],
            'instructor' => ['sometimes', 'string', 'max:255'],
            'day' => ['sometimes', 'string', 'in:Monday,Tuesday,Wednesday,Thursday,Friday,Saturday,Sunday'],
            'time_start' => ['sometimes', 'regex:/^\d{2}:\d{2}(:\d{2})?$/'],
            'time_end' => ['sometimes', 'regex:/^\d{2}:\d{2}(:\d{2})?$/'],
            'room' => ['sometimes', 'string', 'max:50'],
            'units' => ['sometimes', 'integer', 'min:1', 'max:12'],
            'semester' => ['sometimes', 'string', 'max:20'],
            'school_year' => ['sometimes', 'string', 'max:20'],
        ]);

        if (isset($validated['time_start'])) {
            $validated['time_start'] = $this->normalizeTime($validated['time_start']);
        }
        if (isset($validated['time_end'])) {
            $validated['time_end'] = $this->normalizeTime($validated['time_end']);
        }

        $schedule->update($validated);

        return $this->successResponse(
            $schedule->fresh()->load('user:id,name,email,student_id,role'),
            'Schedule updated successfully.'
        );
    }

    public function destroy(string $id): JsonResponse
    {
        $schedule = Schedule::find($id);

        if (! $schedule) {
            return $this->notFoundResponse('Schedule');
        }

        $schedule->delete();

        return $this->successResponse(null, "Schedule #{$id} deleted successfully.");
    }

    private function normalizeTime(string $time): string
    {
        return strlen($time) === 5 ? "{$time}:00" : $time;
    }
}
