<?php

use App\Http\Controllers\WebPagesController;
use Illuminate\Support\Facades\Route;

Route::get('/', [WebPagesController::class, 'welcome']);
Route::get('/privacy', [WebPagesController::class, 'privacy']);
Route::get('/terms', [WebPagesController::class, 'terms']);
Route::get('/delete-account', [WebPagesController::class, 'showDeleteAccount']);
Route::post('/delete-account', [WebPagesController::class, 'deleteAccount'])
    ->middleware('throttle:delete-account-web');


