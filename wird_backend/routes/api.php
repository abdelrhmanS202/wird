<?php

use App\Http\Controllers\Api\V1\AuthController;
use App\Http\Controllers\Api\V1\HifzController;
use App\Http\Controllers\Api\V1\KhatmahController;
use App\Http\Controllers\Api\V1\ProtectionController;
use App\Http\Controllers\Api\V1\WirdController;
use Illuminate\Support\Facades\Route;

Route::prefix('v1')->group(function () {
    // Auth Public
    Route::post('/auth/register', [AuthController::class, 'register']);
    Route::post('/auth/login', [AuthController::class, 'login']);
    Route::post('/auth/google', [AuthController::class, 'googleLogin']);

    // Auth Protected
    Route::middleware('auth:sanctum')->group(function () {
        Route::get('/auth/me', [AuthController::class, 'me']);
        Route::put('/auth/profile', [AuthController::class, 'updateProfile']);
        Route::put('/auth/settings', [AuthController::class, 'updateSettings']);
        Route::delete('/auth/account', [AuthController::class, 'deleteAccount']);
        Route::post('/auth/logout', [AuthController::class, 'logout']);

        // Protection Shield & Personal Temptation Blocker
        Route::get('/protection/settings', [ProtectionController::class, 'getSettings']);
        Route::put('/protection/settings', [ProtectionController::class, 'updateSettings']);
        Route::post('/protection/sync', [ProtectionController::class, 'syncProtection']);
    });

    // Khatmah Routes
    Route::get('/khatmahs', [KhatmahController::class, 'index']);
    Route::get('/khatmahs/current', [KhatmahController::class, 'current']);
    Route::post('/khatmahs', [KhatmahController::class, 'store']);
    Route::post('/khatmahs/progress', [KhatmahController::class, 'logProgress']);
    Route::post('/khatmahs/{id}/activate', [KhatmahController::class, 'activate']);
    Route::delete('/khatmahs/{id}', [KhatmahController::class, 'destroy']);

    // Wirds Routes
    Route::get('/wirds', [WirdController::class, 'index']);
    Route::post('/wirds', [WirdController::class, 'store']);
    Route::put('/wirds/{id}', [WirdController::class, 'update']);
    Route::post('/wirds/{id}/toggle-complete', [WirdController::class, 'toggleComplete']);
    Route::post('/wirds/{id}/progress', [WirdController::class, 'logProgress']);
    Route::post('/wirds/{id}/pending-pledge', [WirdController::class, 'setPendingPledge']);
    Route::delete('/wirds/{id}', [WirdController::class, 'destroy']);

    // Hifz Routes
    Route::get('/hifz/plans', [HifzController::class, 'index']);
    Route::get('/hifz/current', [HifzController::class, 'current']);
    Route::post('/hifz/plans', [HifzController::class, 'store']);
    Route::post('/hifz/plans/{id}/activate', [HifzController::class, 'activate']);
    Route::post('/hifz/sessions', [HifzController::class, 'recordSession']);
    Route::delete('/hifz/plans/{id}', [HifzController::class, 'destroy']);
});
