<?php

namespace App\Services;

use App\Http\Controllers\Api\V1\AnalyticsController;
use App\Models\User;
use Illuminate\Support\Facades\Cache;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Log;
use Illuminate\Support\Facades\Storage;

class AccountPurgeService
{
    /**
     * Permanently delete a user and all associated records (including soft-deleted rows)
     * and clean up uploaded files after transaction commit.
     */
    public function purge(User $user): void
    {
        $userAudioDir = "prayer_audio/{$user->id}";
        $userId = $user->id;
        $audioPaths = [];

        DB::transaction(function () use ($user, &$audioPaths) {
            User::where('id', $user->id)->lockForUpdate()->first();
            $audioPaths = $user->customAudios()->pluck('file_path')->filter()->all();

            $user->tokens()->delete();
            DB::table('sessions')->where('user_id', $user->id)->delete();
            DB::table('password_reset_tokens')->where('email', $user->email)->delete();

            // Delete child records before parent tables
            $user->wirdLogs()->delete();
            $user->hifzSessions()->delete();

            $user->khatmahs()->withTrashed()->forceDelete();
            $user->wirds()->withTrashed()->forceDelete();
            $user->hifzPlans()->withTrashed()->forceDelete();
            $user->spiritualAudits()->delete();
            $user->tasbihLogs()->delete();
            $user->protectionEvents()->delete();
            $user->customAudios()->delete();
            $user->protectionSetting()?->delete();
            $user->prayerSetting()?->delete();
            $user->delete();
        });

        Cache::forget("analytics:ver:{$userId}");
        Cache::forget("quran_transcribe_quota:u:{$userId}:" . now('UTC')->toDateString());
        AnalyticsController::forgetUserCache($userId);

        try {
            foreach (['local', 'public'] as $disk) {
                foreach ($audioPaths as $path) {
                    if (Storage::disk($disk)->exists($path)) {
                        Storage::disk($disk)->delete($path);
                    }
                }
                if (Storage::disk($disk)->exists($userAudioDir)) {
                    Storage::disk($disk)->deleteDirectory($userAudioDir);
                }
            }
        } catch (\Throwable $e) {
            Log::warning('Failed to clean up user audio files during account purge', [
                'user_id' => $userId,
                'error' => $e->getMessage(),
            ]);
        }
    }
}
