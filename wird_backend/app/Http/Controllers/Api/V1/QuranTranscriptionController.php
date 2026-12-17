<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Http;

class QuranTranscriptionController extends Controller
{
    public function transcribe(Request $request): JsonResponse
    {
        $request->validate([
            'file' => ['required', 'file', 'max:5120'],
            'prompt' => ['nullable', 'string', 'max:1000'],
        ]);

        $apiKey = config('services.groq.api_key');
        if (empty($apiKey)) {
            return response()->json([
                'message' => 'Groq API key is not configured on the server.',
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

        $response = Http::withToken($apiKey)
            ->timeout(15)
            ->attach(
                'file',
                file_get_contents($uploadedFile->getRealPath()),
                $uploadedFile->getClientOriginalName() ?: 'ayah.wav'
            )
            ->post('https://api.groq.com/openai/v1/audio/transcriptions', $payload);

        if ($response->failed()) {
            return response()->json([
                'message' => 'Transcription service failed.',
                'status' => $response->status(),
            ], $response->status() === 401 || $response->status() === 403 ? 502 : $response->status());
        }

        return response()->json([
            'text' => $response->json('text', ''),
        ]);
    }
}
