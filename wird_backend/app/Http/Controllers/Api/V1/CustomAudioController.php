<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Models\UserCustomAudio;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Storage;

class CustomAudioController extends Controller
{
    public function index(Request $request): JsonResponse
    {
        $user = $request->user();
        $category = $request->query('category');

        $query = UserCustomAudio::where('user_id', $user->id)->latest();
        if ($category) {
            $query->where('category', $category);
        }

        return response()->json([
            'status' => true,
            'data' => $query->get(),
        ]);
    }

    public function store(Request $request): JsonResponse
    {
        $user = $request->user();

        $validated = $request->validate([
            'category' => 'required|string|in:azan,fajr_azan,pre,fajr_pre,dhikr,wird,general',
            'display_name' => 'nullable|string|max:255',
            'audio' => 'required|file|mimes:mp3,wav,m4a,aac,ogg,mpeg,mpga|max:15360',
        ]);

        $category = $validated['category'];
        $file = $request->file('audio');
        $ext = $file->getClientOriginalExtension() ?: 'mp3';
        $dir = "prayer_audio/{$user->id}";
        $filename = "{$category}_" . time() . '_' . uniqid() . ".{$ext}";

        $path = $file->storeAs($dir, $filename, 'public');
        $publicUrl = asset('storage/' . $path);
        $displayName = $validated['display_name'] ?? $file->getClientOriginalName();

        $audio = UserCustomAudio::create([
            'user_id' => $user->id,
            'category' => $category,
            'display_name' => $displayName,
            'file_path' => $path,
            'public_url' => $publicUrl,
        ]);

        return response()->json([
            'status' => true,
            'message' => 'تم رفع الملف الصوتي وحفظه في مكتبتك بنجاح',
            'data' => $audio,
        ], 201);
    }

    public function destroy(Request $request, int $id): JsonResponse
    {
        $user = $request->user();
        $audio = UserCustomAudio::where('user_id', $user->id)->findOrFail($id);

        if ($audio->file_path && Storage::disk('public')->exists($audio->file_path)) {
            Storage::disk('public')->delete($audio->file_path);
        }
        $audio->delete();

        return response()->json([
            'status' => true,
            'message' => 'تم حذف الملف الصوتي بنجاح',
        ]);
    }
}
