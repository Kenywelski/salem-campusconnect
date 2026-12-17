<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Http\Traits\ApiResponseTrait;
use App\Models\Notification;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class NotificationController extends Controller
{
    use ApiResponseTrait;

    public function index(Request $request): JsonResponse
    {
        $query = Notification::query()
            ->whereBelongsTo($request->user());

        if ($request->boolean('unread')) {
            $query->unread();
        }

        if ($request->filled('type')) {
            $query->byType($request->string('type')->toString());
        }

        $notifications = $query
            ->orderBy('is_read')
            ->orderByDesc('created_at')
            ->orderByDesc('id')
            ->get();

        $unreadCount = Notification::query()
            ->whereBelongsTo($request->user())
            ->unread()
            ->count();

        return $this->successResponse([
            'unread_count' => $unreadCount,
            'notifications' => $notifications,
        ], 'Notifications retrieved successfully.');
    }

    public function show(Request $request, string $id): JsonResponse
    {
        $notification = Notification::query()
            ->whereBelongsTo($request->user())
            ->find($id);

        if (! $notification) {
            return $this->notFoundResponse('Notification');
        }

        return $this->successResponse($notification, 'Notification retrieved successfully.');
    }

    public function markAsRead(Request $request, string $id): JsonResponse
    {
        $notification = Notification::query()
            ->whereBelongsTo($request->user())
            ->find($id);

        if (! $notification) {
            return $this->notFoundResponse('Notification');
        }

        $notification->markAsRead();

        return $this->successResponse($notification->fresh(), 'Notification marked as read.');
    }

    public function destroy(Request $request, string $id): JsonResponse
    {
        $notification = Notification::query()
            ->whereBelongsTo($request->user())
            ->find($id);

        if (! $notification) {
            return $this->notFoundResponse('Notification');
        }

        $notification->delete();

        return $this->successResponse(null, 'Notification deleted successfully.');
    }
}
