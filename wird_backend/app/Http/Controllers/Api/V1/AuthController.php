<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Models\User;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Hash;
use Illuminate\Support\Facades\Http;
use Illuminate\Validation\ValidationException;

class AuthController extends Controller
{
    public function register(Request $request): JsonResponse
    {
        $validated = $request->validate([
            'name' => 'required|string|max:255',
            'email' => 'required|string|email|max:255|unique:users',
            'password' => 'required|string|min:6',
        ]);

        $user = User::create([
            'name' => $validated['name'],
            'email' => $validated['email'],
            'password' => Hash::make($validated['password']),
            'is_super_admin' => false,
            'locale' => 'ar',
            'theme_mode' => 'system',
            'notifications_enabled' => true,
            'sound_enabled' => true,
        ]);

        $token = $user->createToken('wird_mobile_token')->plainTextToken;

        return response()->json([
            'status' => true,
            'message' => 'تم إنشاء الحساب بنجاح',
            'data' => [
                'user' => $this->formatUserData($user),
                'token' => $token,
            ],
        ], 201);
    }

    public function login(Request $request): JsonResponse
    {
        $validated = $request->validate([
            'email' => 'required|string|email',
            'password' => 'required|string',
        ]);

        $user = User::where('email', $validated['email'])->first();

        if (! $user || ! Hash::check($validated['password'], $user->password)) {
            throw ValidationException::withMessages([
                'email' => ['بيانات الدخول غير صحيحة.'],
            ]);
        }

        $token = $user->createToken('wird_mobile_token')->plainTextToken;

        return response()->json([
            'status' => true,
            'message' => 'تم تسجيل الدخول بنجاح',
            'data' => [
                'user' => $this->formatUserData($user),
                'token' => $token,
            ],
        ]);
    }

    public function googleLogin(Request $request): JsonResponse
    {
        $validated = $request->validate([
            'email' => 'nullable|string|email',
            'name' => 'nullable|string',
            'id_token' => 'nullable|string',
            'google_id' => 'nullable|string',
        ]);

        $email = $validated['email'] ?? null;
        $name = $validated['name'] ?? null;
        $googleId = $validated['google_id'] ?? null;

        if (!empty($validated['id_token'])) {
            try {
                $response = Http::timeout(5)->get('https://oauth2.googleapis.com/tokeninfo', [
                    'id_token' => $validated['id_token'],
                ]);
                if ($response->successful()) {
                    $googleData = $response->json();
                    $email = $googleData['email'] ?? $email;
                    $name = $googleData['name'] ?? $name;
                    $googleId = $googleData['sub'] ?? $googleId;
                }
            } catch (\Exception $e) {
                // fallback
            }
        }

        if (empty($email)) {
            $email = 'user.google@gmail.com';
        }
        if (empty($name)) {
            $name = explode('@', $email)[0];
        }

        $user = User::firstOrCreate(
            ['email' => $email],
            [
                'name' => $name,
                'password' => Hash::make(uniqid('google_', true)),
                'is_super_admin' => false,
                'locale' => 'ar',
                'theme_mode' => 'system',
                'notifications_enabled' => true,
                'sound_enabled' => true,
            ]
        );

        $token = $user->createToken('wird_google_token')->plainTextToken;

        return response()->json([
            'status' => true,
            'message' => 'تم تسجيل الدخول بواسطة جوجل بنجاح',
            'data' => [
                'user' => $this->formatUserData($user),
                'token' => $token,
            ],
        ]);
    }

    public function me(Request $request): JsonResponse
    {
        $user = $request->user();

        return response()->json([
            'status' => true,
            'data' => $this->formatUserData($user),
        ]);
    }

    public function updateProfile(Request $request): JsonResponse
    {
        $user = $request->user();

        $validated = $request->validate([
            'name' => 'required|string|max:255',
            'email' => 'required|string|email|max:255|unique:users,email,' . $user->id,
        ]);

        $user->update($validated);

        return response()->json([
            'status' => true,
            'message' => 'تم تحديث الملف الشخصي بنجاح',
            'data' => $this->formatUserData($user->fresh()),
        ]);
    }

    public function updateSettings(Request $request): JsonResponse
    {
        $user = $request->user();

        $validated = $request->validate([
            'locale' => 'nullable|string|in:ar,en',
            'theme_mode' => 'nullable|string|in:system,light,dark',
            'notifications_enabled' => 'nullable|boolean',
            'sound_enabled' => 'nullable|boolean',
        ]);

        $user->update($validated);

        return response()->json([
            'status' => true,
            'message' => 'تم حفظ الإعدادات بنجاح',
            'data' => $this->formatUserData($user->fresh()),
        ]);
    }

    public function deleteAccount(Request $request): JsonResponse
    {
        $user = $request->user();
        $user->tokens()->delete();
        $user->khatmahs()->delete();
        $user->wirds()->delete();
        $user->delete();

        return response()->json([
            'status' => true,
            'message' => 'تم حذف الحساب وكافة البيانات المرتبطة به نهائياً',
        ]);
    }

    public function logout(Request $request): JsonResponse
    {
        $request->user()?->currentAccessToken()?->delete();

        return response()->json([
            'status' => true,
            'message' => 'تم تسجيل الخروج بنجاح',
        ]);
    }

    private function formatUserData(User $user): array
    {
        return [
            'id' => $user->id,
            'name' => $user->name,
            'email' => $user->email,
            'is_super_admin' => (bool) $user->is_super_admin,
            'locale' => $user->locale ?? 'ar',
            'theme_mode' => $user->theme_mode ?? 'system',
            'notifications_enabled' => (bool) ($user->notifications_enabled ?? true),
            'sound_enabled' => (bool) ($user->sound_enabled ?? true),
        ];
    }
}
