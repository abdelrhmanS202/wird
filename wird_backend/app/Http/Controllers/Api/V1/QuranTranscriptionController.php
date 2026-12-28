<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Cache;
use Illuminate\Support\Facades\Http;
use Illuminate\Support\Facades\Log;

class QuranTranscriptionController extends Controller
{
    public const DAILY_QUOTA_PER_USER = 150;
    public const DAILY_QUOTA_PER_IP = 400;

    public function transcribe(Request $request): JsonResponse
    {
        $request->validate([
            'file' => [
                'required',
                'file',
                'max:5120',
                'mimes:wav,mp3,m4a,ogg,oga,webm,mp4,aac,flac,mpga',
            ],
            'prompt' => ['nullable', 'string', 'max:1000'],
        ]);

        $user = $request->user();
        $utcDate = now('UTC')->toDateString();
        $ttl = now('UTC')->endOfDay();

        // Key daily quota strictly by UTC date (prevents user timezone-switching bypass)
        // and reserve slots atomically BEFORE making the paid Groq API call (prevents TOCTOU race).
        $userQuotaKey = "quran_transcribe_quota:u:{$user->id}:{$utcDate}";
        $ipHash = sha1((string) $request->ip());
        $ipQuotaKey = "quran_transcribe_quota:ip:{$ipHash}:{$utcDate}";

        Cache::add($userQuotaKey, 0, $ttl);
        Cache::add($ipQuotaKey, 0, $ttl);

        $reservedUserCount = (int) Cache::increment($userQuotaKey);
        if ($reservedUserCount > self::DAILY_QUOTA_PER_USER) {
            Cache::decrement($userQuotaKey);
            return response()->json([
                'status' => false,
                'message' => 'لقد تجاوزت الحد اليومي المسموح به لخدمة التسميع الصوتي.',
            ], 429);
        }

        $reservedIpCount = (int) Cache::increment($ipQuotaKey);
        if ($reservedIpCount > self::DAILY_QUOTA_PER_IP) {
            Cache::decrement($userQuotaKey);
            Cache::decrement($ipQuotaKey);
            return response()->json([
                'status' => false,
                'message' => 'تم تجاوز الحد اليومي المسموح به من هذا العنوان، يرجى المحاولة غداً.',
            ], 429);
        }

        $apiKey = config('services.groq.api_key');
        if (empty($apiKey)) {
            Cache::decrement($userQuotaKey);
            Cache::decrement($ipQuotaKey);
            return response()->json([
                'status' => false,
                'message' => 'خدمة التسميع الصوتي غير متاحة حالياً.',
            ], 503);
        }

        $uploadedFile = $request->file('file');
        $payload = [
            'model' => 'whisper-large-v3-turbo',
            'language' => 'ar',
            'response_format' => 'json',
            'temperature' => '0',
        ];

        $prompt = $request->input('prompt');
        if (!empty($prompt)) {
            $payload['prompt'] = $prompt;
        }

        $stream = @fopen($uploadedFile->getRealPath(), 'r');
        if ($stream === false) {
            Cache::decrement($userQuotaKey);
            Cache::decrement($ipQuotaKey);
            return response()->json([
                'status' => false,
                'message' => 'تعذر قراءة الملف الصوتي المرفوع.',
            ], 422);
        }

        try {
            $ext = strtolower((string) $uploadedFile->extension()) ?: 'wav';
            $response = Http::withToken($apiKey)
                ->timeout(15)
                ->attach('file', $stream, "ayah.{$ext}")
                ->post('https://api.groq.com/openai/v1/audio/transcriptions', $payload);
        } catch (\Throwable $e) {
            Log::error('Quran transcription upstream request failed', [
                'user_id' => $user->id,
                'exception' => $e::class,
                'message' => $e->getMessage(),
            ]);

            return response()->json([
                'status' => false,
                'message' => 'تعذر الاتصال بخدمة التسميع الصوتي، يرجى المحاولة لاحقاً.',
            ], 503);
        } finally {
            if (is_resource($stream)) {
                fclose($stream);
            }
        }

        if ($response->failed()) {
            $upstreamStatus = $response->status();
            Log::error('Quran transcription upstream error response', [
                'user_id' => $user->id,
                'upstream_status' => $upstreamStatus,
            ]);

            $httpCode = match (true) {
                $upstreamStatus === 401 || $upstreamStatus === 403 => 502,
                $upstreamStatus === 429 => 429,
                $upstreamStatus >= 500 => 503,
                default => 502,
            };

            return response()->json([
                'status' => false,
                'message' => 'تعذرت معالجة الصوت حالياً.',
            ], $httpCode);
        }

        return response()->json([
            'status' => true,
            'text' => $response->json('text', ''),
        ]);
    }
}
