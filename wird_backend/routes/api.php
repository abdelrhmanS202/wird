<?php

use App\Http\Controllers\Api\V1\AnalyticsController;
use App\Http\Controllers\Api\V1\AuthController;
use App\Http\Controllers\Api\V1\DailySpiritualAuditController;
use App\Http\Controllers\Api\V1\HifzController;
use App\Http\Controllers\Api\V1\KhatmahController;
use App\Http\Controllers\Api\V1\CustomAudioController;
use App\Http\Controllers\Api\V1\PrayerSettingController;
use App\Http\Controllers\Api\V1\ProtectionController;
use App\Http\Controllers\Api\V1\QuranTranscriptionController;
use App\Http\Controllers\Api\V1\SyncController;
use App\Http\Controllers\Api\V1\TasbihController;
use App\Http\Controllers\Api\V1\WirdController;
use Illuminate\Support\Facades\Route;

Route::prefix('v1')->group(function () {
    // Public Auth with Composite Rate Limiting (email + IP)
    Route::middleware('throttle:auth-login')->group(function () {
        Route::post('/auth/register', [AuthController::class, 'register']);
        Route::post('/auth/login', [AuthController::class, 'login']);
        Route::post('/auth/google', [AuthController::class, 'googleLogin']);
    });

    // Authenticated Routes Protected with Sanctum & Rate Limiting
    Route::middleware(['auth:sanctum', 'throttle:120,1'])->group(function () {
        // Online Quran Voice Recitation Proxy (authenticated + strict throttle, keeps GROQ_API_KEY server-side)
        Route::post('/quran/transcribe', [QuranTranscriptionController::class, 'transcribe'])
            ->middleware('throttle:15,1');

        // User Profile & Settings
        Route::get('/auth/me', [AuthController::class, 'me']);
        Route::put('/auth/profile', [AuthController::class, 'updateProfile']);
        Route::put('/auth/settings', [AuthController::class, 'updateSettings']);
        Route::post('/auth/refresh-token', [AuthController::class, 'refreshToken']);
        Route::delete('/auth/account', [AuthController::class, 'deleteAccount']);
        Route::post('/auth/logout', [AuthController::class, 'logout']);

        // Daily Spiritual Audit (محاسبة النفس الليلية)
        Route::get('/audit/today', [DailySpiritualAuditController::class, 'today']);
        Route::post('/audit/toggle', [DailySpiritualAuditController::class, 'toggleQuestion']);
        Route::get('/audit/history', [DailySpiritualAuditController::class, 'history']);

        // Protection Shield & Temptation Blocker
        Route::get('/protection/settings', [ProtectionController::class, 'getSettings']);
        Route::put('/protection/settings', [ProtectionController::class, 'updateSettings']);
        Route::post('/protection/sync', [ProtectionController::class, 'syncProtection']);
        Route::post('/protection/events', [ProtectionController::class, 'logEvent']);

        // Prayer & Adhan Settings (Per-User Sound & Behavior Preferences)
        Route::get('/prayer/settings', [PrayerSettingController::class, 'getSettings']);
        Route::put('/prayer/settings', [PrayerSettingController::class, 'updateSettings']);
        Route::post('/prayer/custom-audio', [PrayerSettingController::class, 'uploadCustomAudio'])
            ->middleware('throttle:10,1');

        // Reusable Custom Audio Library (Adhan, Pre-Prayer, General Dhikr, Wird)
        Route::get('/custom-audios', [CustomAudioController::class, 'index']);
        Route::post('/custom-audios', [CustomAudioController::class, 'store'])
            ->middleware('throttle:10,1');
        Route::get('/custom-audios/{id}/stream', [CustomAudioController::class, 'stream'])->whereNumber('id');
        Route::delete('/custom-audios/{id}', [CustomAudioController::class, 'destroy'])->whereNumber('id');

        // Khatmah Routes
        Route::get('/khatmahs', [KhatmahController::class, 'index']);
        Route::get('/khatmahs/current', [KhatmahController::class, 'current']);
        Route::get('/khatmahs/logs', [KhatmahController::class, 'logs']);
        Route::post('/khatmahs', [KhatmahController::class, 'store']);
        Route::post('/khatmahs/progress', [KhatmahController::class, 'logProgress']);
        Route::post('/khatmahs/{id}/activate', [KhatmahController::class, 'activate'])->whereNumber('id');
        Route::delete('/khatmahs/{id}', [KhatmahController::class, 'destroy'])->whereNumber('id');

        // Wirds Routes
        Route::get('/wirds', [WirdController::class, 'index']);
        Route::get('/wirds/logs', [WirdController::class, 'logs']);
        Route::post('/wirds', [WirdController::class, 'store']);
        Route::put('/wirds/{id}', [WirdController::class, 'update'])->whereNumber('id');
        Route::post('/wirds/{id}/toggle-complete', [WirdController::class, 'toggleComplete'])->whereNumber('id');
        Route::post('/wirds/{id}/progress', [WirdController::class, 'logProgress'])->whereNumber('id');
        Route::post('/wirds/{id}/pending-pledge', [WirdController::class, 'setPendingPledge'])->whereNumber('id');
        Route::delete('/wirds/{id}', [WirdController::class, 'destroy'])->whereNumber('id');
        Route::delete('/wirds', [WirdController::class, 'destroyAll']);

        // Hifz Routes
        Route::get('/hifz/plans', [HifzController::class, 'index']);
        Route::get('/hifz/current', [HifzController::class, 'current']);
        Route::get('/hifz/sessions', [HifzController::class, 'sessions']);
        Route::post('/hifz/plans', [HifzController::class, 'store']);
        Route::post('/hifz/plans/{id}/activate', [HifzController::class, 'activate'])->whereNumber('id');
        Route::post('/hifz/sessions', [HifzController::class, 'recordSession']);
        Route::delete('/hifz/plans/{id}', [HifzController::class, 'destroy'])->whereNumber('id');

        // Offline-First Sync Endpoint
        Route::post('/sync', [SyncController::class, 'sync']);

        // Daily Tasbih & Analytics Dashboard
        Route::get('/tasbih/today', [TasbihController::class, 'today']);
        Route::post('/tasbih/sync', [TasbihController::class, 'sync']);
        Route::get('/analytics/dashboard', [AnalyticsController::class, 'dashboard']);
    });
});
