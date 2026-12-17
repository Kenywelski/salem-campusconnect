<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Http\Traits\ApiResponseTrait;
use App\Models\Event;
use App\Models\EventRsvp;
use Illuminate\Database\Eloquent\Builder;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class EventController extends Controller
{
    use ApiResponseTrait;

    public function index(Request $request): JsonResponse
    {
        $query = Event::query()
            ->with('organizer:id,name,role')
            ->withCount([
                'rsvps as rsvp_count' => function (Builder $builder): void {
                    $builder->where('status', 'confirmed');
                },
            ]);

        if ($request->filled('category')) {
            $query->byCategory($request->string('category')->toString());
        }

        if ($request->filled('status')) {
            $query->where('status', $request->string('status')->toString());
        }

        if ($request->boolean('free')) {
            $query->free();
        }

        $events = $query
            ->orderBy('event_date')
            ->orderBy('id')
            ->get();

        return $this->successResponse($events, 'Events retrieved successfully.');
    }

    public function show(string $id): JsonResponse
    {
        $event = Event::query()
            ->with(['organizer:id,name,role', 'attendees:id,name,role'])
            ->withCount([
                'rsvps as rsvp_count' => function (Builder $builder): void {
                    $builder->where('status', 'confirmed');
                },
            ])
            ->find($id);

        if (! $event) {
            return $this->notFoundResponse('Event');
        }

        return $this->successResponse($event, 'Event retrieved successfully.');
    }

    public function store(Request $request): JsonResponse
    {
        $validated = $request->validate([
            'title' => ['required', 'string', 'max:255'],
            'description' => ['required', 'string'],
            'location' => ['required', 'string', 'max:255'],
            'event_date' => ['required', 'date', 'after_or_equal:today'],
            'time_start' => ['required', 'date_format:H:i'],
            'time_end' => ['nullable', 'date_format:H:i', 'after:time_start'],
            'capacity' => ['nullable', 'integer', 'min:1'],
            'category' => ['required', 'string', 'max:100'],
            'is_free' => ['nullable', 'boolean'],
            'contact_email' => ['nullable', 'email'],
            'registration_deadline' => ['nullable', 'date', 'before_or_equal:event_date'],
        ]);

        $event = Event::create([
            ...$validated,
            'user_id' => $request->user()->id,
            'status' => 'upcoming',
            'is_free' => $validated['is_free'] ?? true,
        ]);

        $event->load('organizer:id,name,role');

        return $this->createdResponse($event, 'Event created successfully.');
    }

    public function update(Request $request, string $id): JsonResponse
    {
        $event = Event::find($id);

        if (! $event) {
            return $this->notFoundResponse('Event');
        }

        $validated = $request->validate([
            'title' => ['sometimes', 'string', 'max:255'],
            'description' => ['sometimes', 'string'],
            'location' => ['sometimes', 'string', 'max:255'],
            'event_date' => ['sometimes', 'date'],
            'time_start' => ['sometimes', 'regex:/^\d{2}:\d{2}(:\d{2})?$/'],
            'time_end' => ['nullable', 'regex:/^\d{2}:\d{2}(:\d{2})?$/'],
            'capacity' => ['sometimes', 'integer', 'min:1'],
            'category' => ['sometimes', 'string', 'max:100'],
            'status' => ['sometimes', 'in:upcoming,ongoing,past,cancelled'],
            'is_free' => ['sometimes', 'boolean'],
            'contact_email' => ['sometimes', 'nullable', 'email'],
            'registration_deadline' => ['sometimes', 'nullable', 'date'],
        ]);

        $event->update($validated);

        return $this->successResponse(
            $event->fresh()->load('organizer:id,name,role'),
            'Event updated successfully.'
        );
    }

    public function destroy(string $id): JsonResponse
    {
        $event = Event::find($id);

        if (! $event) {
            return $this->notFoundResponse('Event');
        }

        $event->delete();

        return $this->successResponse(null, "Event #{$id} deleted successfully.");
    }

    public function rsvp(Request $request, string $id): JsonResponse
    {
        $event = Event::find($id);

        if (! $event) {
            return $this->notFoundResponse('Event');
        }

        $existing = EventRsvp::query()
            ->where('user_id', $request->user()->id)
            ->where('event_id', $event->id)
            ->first();

        if ($existing) {
            return $this->errorResponse('Already RSVPed.', 409);
        }

        if ($event->is_full) {
            return $this->errorResponse('Event fully booked.', 409);
        }

        if ($event->registration_deadline && now()->gt($event->registration_deadline->endOfDay())) {
            return $this->errorResponse('Registration deadline has passed.', 422);
        }

        $rsvp = EventRsvp::create([
            'user_id' => $request->user()->id,
            'event_id' => $event->id,
            'status' => 'confirmed',
            'rsvp_at' => now(),
        ]);

        return $this->createdResponse([
            'rsvp_id' => $rsvp->id,
            'event_id' => $event->id,
            'event_title' => $event->title,
            'event_date' => $event->event_date?->toDateString(),
            'event_location' => $event->location,
            'user_name' => $request->user()->name,
            'status' => 'confirmed',
            'rsvp_at' => $rsvp->rsvp_at?->toDateTimeString(),
        ], 'RSVP confirmed!');
    }
}
