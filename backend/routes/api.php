<?php

use App\Http\Controllers\Api\V1\AnnouncementController;
use App\Http\Controllers\Api\V1\AuthController;
use App\Http\Controllers\Api\V1\ChatbotController;
use App\Http\Controllers\Api\V1\EventController;
use App\Http\Controllers\Api\V1\NotificationController;
use App\Http\Controllers\Api\V1\ScheduleController;
use App\Http\Controllers\Api\V1\StudentController;
use App\Http\Middleware\EnsureIsAdmin;
use App\Http\Middleware\EnsureIsFaculty;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Route;

/*
CampusConnect API Routes - v1
All routes here are prefixed with /api automatically by Laravel.
*/

Route::get('/v1/health', function () {
    return response()->json([
        'success' => true,
        'message' => 'CampusConnect API is running.',
        'version' => '1.0.0',
        'database' => config('database.default'),
        'timestamp' => now()->toDateTimeString(),
    ], 200);
});

Route::get('/v1/health/db', function () {
    try {
        DB::connection()->select('SELECT 1');

        return response()->json([
            'success' => true,
            'message' => 'Database connection is healthy.',
            'driver' => DB::connection()->getDriverName(),
            'timestamp' => now()->toDateTimeString(),
        ], 200);
    } catch (\Throwable $exception) {
        return response()->json([
            'success' => false,
            'message' => 'Database connection failed.',
            'driver' => config('database.default'),
            'error' => config('app.debug') ? $exception->getMessage() : 'Unable to reach database.',
        ], 503);
    }
});

Route::prefix('v1/auth')->group(function () {
    Route::post('/register', [AuthController::class, 'register']);
    Route::post('/login', [AuthController::class, 'login']);
});

Route::prefix('v1/auth')->middleware('auth:sanctum')->group(function () {
    Route::post('/logout', [AuthController::class, 'logout']);
    Route::post('/logout-all', [AuthController::class, 'logoutAll']);
    Route::get('/me', [AuthController::class, 'me']);
    Route::put('/me', [AuthController::class, 'updateProfile']);
    Route::put('/profile', [AuthController::class, 'updateProfile']);
});

Route::prefix('v1')->middleware('auth:sanctum')->group(function () {
    Route::get('/announcements', [AnnouncementController::class, 'index']);
    Route::get('/announcements/{id}', [AnnouncementController::class, 'show']);
    Route::get('/events', [EventController::class, 'index']);
    Route::get('/events/{id}', [EventController::class, 'show']);
    Route::post('/events/{id}/rsvp', [EventController::class, 'rsvp']);
    Route::get('/schedules', [ScheduleController::class, 'index']);
    Route::get('/notifications', [NotificationController::class, 'index']);
    Route::get('/notifications/{id}', [NotificationController::class, 'show']);
    Route::patch('/notifications/{id}/read', [NotificationController::class, 'markAsRead']);
    Route::delete('/notifications/{id}', [NotificationController::class, 'destroy']);
    Route::post('/chatbot', [ChatbotController::class, 'chat']);
    Route::get('/chatbot/history', [ChatbotController::class, 'history']);

    // Staff (faculty) and Admin CRUD: Announcements & Class Schedules only
    Route::middleware(EnsureIsFaculty::class)->group(function () {
        Route::post('/announcements', [AnnouncementController::class, 'store']);
        Route::put('/announcements/{id}', [AnnouncementController::class, 'update']);
        Route::delete('/announcements/{id}', [AnnouncementController::class, 'destroy']);

        Route::get('/admin/schedules', [ScheduleController::class, 'adminIndex']);
        Route::get('/schedules/users', [ScheduleController::class, 'scheduleUsers']);
        Route::post('/schedules', [ScheduleController::class, 'store']);
        Route::put('/schedules/{id}', [ScheduleController::class, 'update']);
        Route::delete('/schedules/{id}', [ScheduleController::class, 'destroy']);
    });

    // Admin-only CRUD: Users, Students, and Events
    Route::middleware(EnsureIsAdmin::class)->group(function () {
        Route::apiResource('students', StudentController::class);

        Route::post('/events', [EventController::class, 'store']);
        Route::put('/events/{id}', [EventController::class, 'update']);
        Route::delete('/events/{id}', [EventController::class, 'destroy']);

        Route::get('/users', [AuthController::class, 'indexUsers']);
        Route::post('/users', [AuthController::class, 'storeUser']);
        Route::get('/users/{id}', [AuthController::class, 'showUser']);
        Route::put('/users/{id}', [AuthController::class, 'updateUser']);
        Route::delete('/users/{id}', [AuthController::class, 'destroyUser']);
    });
});
