<?php

namespace App\Services;

use App\Models\User;
use App\Models\UserCustomAudio;
use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Storage;
use Illuminate\Support\Str;
use Illuminate\Validation\ValidationException;

class AudioUploadService
{
    public const MAX_FILES_PER_USER = 25;

    public const MAX_TOTAL_BYTES_PER_USER = 157286400; // 150 MB

    private const ALLOWED_EXTENSIONS = [
        'mp3',
        'wav',
        'm4a',
        'aac',
        'ogg',
        'oga',
        'mpga',
        'mpeg',
    ];

    /**
     * Validates per-user count and byte quotas atomically under a user row lock,
     * derives extension from server-side MIME detection, stores audio on private local disk,
     * and creates the UserCustomAudio record pointing to the authenticated stream route.
     *
     * @return array{audio: UserCustomAudio, path: string, public_url: string, display_name: string}
     */
    public function storeForUser(
        User $user,
        UploadedFile $file,
        string $prefix,
        ?string $displayName = null,
        ?string $category = null
    ): array {
        $incomingBytes = (int) ($file->getSize() ?: 0);

        // Derive extension from server-side MIME detection (never trust client filename extension)
        $guessedExt = strtolower((string) $file->extension());
        $ext = in_array($guessedExt, self::ALLOWED_EXTENSIONS, true) ? $guessedExt : 'mp3';

        $safePrefix = preg_replace('/[^a-z0-9_]/i', '', $prefix) ?: 'audio';
        $dir = "prayer_audio/{$user->id}";
        $filename = "{$safePrefix}_" . Str::uuid()->toString() . ".{$ext}";

        // Perform heavy file write OUTSIDE the DB row lock; delete on rollback/quota error
        $storedPath = $file->storeAs($dir, $filename, 'local');
        if ($storedPath === false) {
            throw new \RuntimeException('Failed to store uploaded audio file.');
        }

        try {
            return DB::transaction(function () use ($user, $file, $safePrefix, $displayName, $category, $incomingBytes, $storedPath) {
                User::where('id', $user->id)->lockForUpdate()->first();

                $existingAudios = UserCustomAudio::where('user_id', $user->id)->get(['id', 'file_path']);
                if ($existingAudios->count() >= self::MAX_FILES_PER_USER) {
                    throw ValidationException::withMessages([
                        'audio' => ['لقد وصلت إلى الحد الأقصى لعدد الملفات الصوتية المسموح بها (25 ملفاً). يرجى حذف ملف قديم أولاً.'],
                    ]);
                }

                $totalBytes = $incomingBytes;
                foreach ($existingAudios as $existing) {
                    if (!$existing->file_path) {
                        continue;
                    }
                    if (Storage::disk('local')->exists($existing->file_path)) {
                        $totalBytes += (int) Storage::disk('local')->size($existing->file_path);
                    } elseif (Storage::disk('public')->exists($existing->file_path)) {
                        $totalBytes += (int) Storage::disk('public')->size($existing->file_path);
                    }
                }

                if ($totalBytes > self::MAX_TOTAL_BYTES_PER_USER) {
                    throw ValidationException::withMessages([
                        'audio' => ['لقد تجاوزت الحد الأقصى لمساحة التخزين الصوتية المسموح بها (150 ميجابايت). يرجى حذف ملف قديم أولاً.'],
                    ]);
                }

                $cleanName = trim((string) ($displayName ?: pathinfo($file->getClientOriginalName(), PATHINFO_FILENAME)));
                if ($cleanName === '') {
                    $cleanName = 'صوت مخصص';
                }
                $cleanName = Str::limit($cleanName, 200, '');

                $audio = UserCustomAudio::create([
                    'user_id' => $user->id,
                    'category' => $category ?: $safePrefix,
                    'display_name' => $cleanName,
                    'file_path' => $storedPath,
                    'public_url' => '',
                ]);

                $baseUrl = rtrim((string) config('app.url', url('/')), '/');
                $streamUrl = "{$baseUrl}/api/v1/custom-audios/{$audio->id}/stream";
                $audio->public_url = $streamUrl;
                $audio->save();

                return [
                    'audio' => $audio,
                    'path' => $storedPath,
                    'public_url' => $streamUrl,
                    'display_name' => $cleanName,
                ];
            });
        } catch (\Throwable $e) {
            if ($storedPath) {
                $this->deleteQuietly($storedPath);
            }
            throw $e;
        }
    }

    public function deleteQuietly(?string $path): void
    {
        if (!$path) {
            return;
        }
        foreach (['local', 'public'] as $disk) {
            if (Storage::disk($disk)->exists($path)) {
                Storage::disk($disk)->delete($path);
            }
        }
    }
}
