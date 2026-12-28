<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Http\Resources\UserCustomAudioResource;
use App\Models\PrayerSetting;
use App\Models\UserCustomAudio;
use App\Services\AudioUploadService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Storage;
use Symfony\Component\HttpFoundation\BinaryFileResponse;

class CustomAudioController extends Controller
{
    public function __construct(
        private readonly AudioUploadService $audioUploadService
    ) {}

    public function index(Request $request): JsonResponse
    {
        $user = $request->user();
        $validated = $request->validate([
            'category' => 'nullable|string|in:azan,fajr_azan,pre,fajr_pre,dhikr,wird,general',
        ]);

        $query = UserCustomAudio::where('user_id', $user->id)->latest();
        if (!empty($validated['category'])) {
            $query->where('category', $validated['category']);
        }

        return response()->json([
            'status' => true,
            'data' => UserCustomAudioResource::collection($query->limit(50)->get()),
        ]);
    }

    public function store(Request $request): JsonResponse
    {
        $user = $request->user();

        $validated = $request->validate([
            'category' => 'required|string|in:azan,fajr_azan,pre,fajr_pre,dhikr,wird,general',
            'display_name' => 'nullable|string|max:255',
            'audio' => 'required|file|mimes:mp3,wav,m4a,aac,ogg,oga,mpeg,mpga|max:15360',
        ]);

        $stored = $this->audioUploadService->storeForUser(
            $user,
            $request->file('audio'),
            $validated['category'],
            $validated['display_name'] ?? null,
            $validated['category']
        );

        return response()->json([
            'status' => true,
            'message' => 'تم رفع الملف الصوتي وحفظه في مكتبتك بنجاح',
            'data' => new UserCustomAudioResource($stored['audio']),
        ], 201);
    }

    public function stream(Request $request, int $id): BinaryFileResponse|JsonResponse
    {
        $user = $request->user();
        $audio = UserCustomAudio::where('user_id', $user->id)->find($id);

        if (!$audio) {
            return response()->json([
                'status' => false,
                'message' => 'الملف الصوتي غير موجود أو غير مصرح بالوصول إليه.',
            ], 404);
        }

        $disk = null;
        if ($audio->file_path && Storage::disk('local')->exists($audio->file_path)) {
            $disk = 'local';
        } elseif ($audio->file_path && Storage::disk('public')->exists($audio->file_path)) {
            $disk = 'public';
        }

        if ($disk === null) {
            return response()->json([
                'status' => false,
                'message' => 'تعذر العثور على الملف الصوتي في الخادم.',
            ], 404);
        }

        return response()->file(Storage::disk($disk)->path($audio->file_path));
    }

    public function destroy(Request $request, int $id): JsonResponse
    {
        $user = $request->user();
        $audio = UserCustomAudio::where('user_id', $user->id)->find($id);

        if (!$audio) {
            return response()->json([
                'status' => false,
                'message' => 'الملف الصوتي غير موجود أو غير مصرح بحذفه.',
            ], 404);
        }

        $filePath = $audio->file_path;
        $publicUrl = $audio->public_url;

        DB::transaction(function () use ($user, $audio, $publicUrl) {
            $audio->delete();

            if ($publicUrl) {
                $settings = PrayerSetting::where('user_id', $user->id)->lockForUpdate()->first();
                if ($settings) {
                    $urlToNameMap = [
                        'custom_azan_url' => 'custom_azan_name',
                        'custom_pre_sound_url' => 'custom_pre_sound_name',
                        'general_dhikr_custom_sound_url' => 'general_dhikr_custom_sound_name',
                        'wird_custom_sound_url' => 'wird_custom_sound_name',
                    ];
                    $dirty = false;
                    foreach ($urlToNameMap as $urlCol => $nameCol) {
                        if ($settings->{$urlCol} === $publicUrl) {
                            $settings->{$urlCol} = null;
                            $settings->{$nameCol} = null;
                            if ($urlCol === 'custom_azan_url' && $settings->azan_voice === 'custom') {
                                $settings->azan_voice = 'naqshbandi';
                            } elseif ($urlCol === 'custom_pre_sound_url' && $settings->pre_prayer_sound === 'custom') {
                                $settings->pre_prayer_sound = 'takbeer_gentle';
                            } elseif ($urlCol === 'general_dhikr_custom_sound_url' && $settings->general_dhikr_sound_id === 'custom') {
                                $settings->general_dhikr_sound_id = 'soft_chime';
                            }
                            $dirty = true;
                        }
                    }
                    if ($dirty) {
                        $settings->save();
                    }
                }
            }
        });

        $this->audioUploadService->deleteQuietly($filePath);

        return response()->json([
            'status' => true,
            'message' => 'تم حذف الملف الصوتي بنجاح',
        ]);
    }
}
