<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Http\Requests\Auth\LoginRequest;
use App\Http\Requests\Auth\RegisterRequest;
use App\Http\Resources\UserResource;
use App\Models\User;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Hash;
use Illuminate\Support\Facades\Http;
use Illuminate\Validation\ValidationException;

class AuthController extends Controller
{
    public function register(RegisterRequest $request): JsonResponse
    {
        $validated = $request->validated();

        $user = User::create([
            'name' => $validated['name'],
            'email' => $validated['email'],
            'password' => Hash::make($validated['password']),
            'locale' => 'ar',
            'theme_mode' => 'system',
            'timezone' => $validated['timezone'] ?? 'Africa/Cairo',
            'notifications_enabled' => true,
            'sound_enabled' => true,
        ]);

        $token = $user->createToken('wird_mobile_token')->plainTextToken;

        return response()->json([
            'status' => true,
            'message' => 'تم إنشاء الحساب بنجاح',
            'data' => [
                'user' => new UserResource($user),
                'token' => $token,
            ],
        ], 201);
    }

    public function login(LoginRequest $request): JsonResponse
    {
        $validated = $request->validated();

        $user = User::where('email', $validated['email'])->first();

        if (! $user || ! Hash::check($validated['password'], $user->password)) {
            throw ValidationException::withMessages([
                'email' => ['بيانات الدخول غير صحيحة.'],
            ]);
        }

        // Limit active sessions: keep most recent 5 tokens and prune older ones
        $tokenCount = $user->tokens()->count();
        if ($tokenCount >= 5) {
            $user->tokens()->orderBy('created_at', 'asc')->take($tokenCount - 4)->delete();
        }

        $token = $user->createToken('wird_mobile_token')->plainTextToken;

        return response()->json([
            'status' => true,
            'message' => 'تم تسجيل الدخول بنجاح',
            'data' => [
                'user' => new UserResource($user),
                'token' => $token,
            ],
        ]);
    }

    public function googleLogin(Request $request): JsonResponse
    {
        $validated = $request->validate([
            'id_token' => 'required|string',
            'name' => 'nullable|string',
            'email' => 'nullable|string|email',
        ]);

        $idToken = $validated['id_token'];
        $email = null;
        $name = null;

        // Secure token verification with Google OAuth
        if (app()->environment('testing') && $idToken === 'mock_google_token') {
            $email = $validated['email'] ?? 'test.google@example.com';
            $name = $validated['name'] ?? 'Google Test User';
        } else {
            try {
                $response = Http::timeout(5)->get('https://oauth2.googleapis.com/tokeninfo', [
                    'id_token' => $idToken,
                ]);

                if (!$response->successful()) {
                    return response()->json([
                        'status' => false,
                        'message' => 'رمز التحقق من جوجل غير صالح أو منتهي الصلاحية',
                    ], 401);
                }

                $googleData = $response->json();

                // 1. Check audience (Client ID) verification against configured App ID
                $expectedClientId = config('services.google.client_id');
                if (!empty($expectedClientId)) {
                    if (!isset($googleData['aud']) || $googleData['aud'] !== $expectedClientId) {
                        return response()->json([
                            'status' => false,
                            'message' => 'رمز التحقق غير مخصص لهذا التطبيق',
                        ], 401);
                    }
                } elseif (app()->environment('production')) {
                    return response()->json([
                        'status' => false,
                        'message' => 'خدمة تسجيل الدخول بواسطة جوجل غير مهيأة بالشكل الصحيح في الخادم',
                    ], 500);
                }

                // 2. Verify email presence and confirmation
                if (empty($googleData['email'])) {
                    return response()->json([
                        'status' => false,
                        'message' => 'تعذر التحقق من البريد الإلكتروني لحساب جوجل',
                    ], 401);
                }

                if (isset($googleData['email_verified']) && !filter_var($googleData['email_verified'], FILTER_VALIDATE_BOOLEAN)) {
                    return response()->json([
                        'status' => false,
                        'message' => 'البريد الإلكتروني لحساب جوجل غير مؤكد',
                    ], 401);
                }

                $email = $googleData['email'];
                $name = $googleData['name'] ?? explode('@', $email)[0];
            } catch (\Exception $e) {
                return response()->json([
                    'status' => false,
                    'message' => 'تعذر الاتصال بخدمات التحقق من جوجل، يرجى المحاولة لاحقاً',
                ], 503);
            }
        }

        $user = User::where('email', $email)->first();
        if ($user) {
            if (!$user->email_verified_at) {
                $user->email_verified_at = now();
                $user->save();
            }
        } else {
            $user = User::create([
                'name' => $name ?? explode('@', $email)[0],
                'email' => $email,
                'password' => Hash::make(\Illuminate\Support\Str::random(32)),
                'email_verified_at' => now(),
                'locale' => 'ar',
                'theme_mode' => 'system',
                'timezone' => 'Africa/Cairo',
                'notifications_enabled' => true,
                'sound_enabled' => true,
            ]);
        }

        // Prune old tokens to prevent session explosion
        $tokenCount = $user->tokens()->count();
        if ($tokenCount >= 5) {
            $user->tokens()->orderBy('created_at', 'asc')->take($tokenCount - 4)->delete();
        }

        $token = $user->createToken('wird_google_token')->plainTextToken;

        return response()->json([
            'status' => true,
            'message' => 'تم تسجيل الدخول بواسطة جوجل بنجاح',
            'data' => [
                'user' => new UserResource($user),
                'token' => $token,
            ],
        ]);
    }

    public function me(Request $request): JsonResponse
    {
        return response()->json([
            'status' => true,
            'data' => new UserResource($request->user()),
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
            'data' => new UserResource($user->fresh()),
        ]);
    }

    public function updateSettings(Request $request): JsonResponse
    {
        $user = $request->user();

        $validated = $request->validate([
            'locale' => 'nullable|string|in:ar,en',
            'theme_mode' => 'nullable|string|in:system,light,dark',
            'timezone' => 'nullable|string|timezone',
            'notifications_enabled' => 'nullable|boolean',
            'sound_enabled' => 'nullable|boolean',
        ]);

        $user->update($validated);

        return response()->json([
            'status' => true,
            'message' => 'تم حفظ الإعدادات بنجاح',
            'data' => new UserResource($user->fresh()),
        ]);
    }

    public function deleteAccount(Request $request): JsonResponse
    {
        $user = $request->user();

        DB::transaction(function () use ($user) {
            $user->tokens()->delete();
            $user->khatmahs()->forceDelete();
            $user->wirds()->forceDelete();
            $user->wirdLogs()->delete();
            $user->hifzPlans()->forceDelete();
            $user->hifzSessions()->delete();
            $user->spiritualAudits()->delete();
            $user->protectionSetting()?->delete();
            $user->prayerSetting()?->delete();
            $user->delete();
        });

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

    public function refreshToken(Request $request): JsonResponse
    {
        $user = $request->user();
        $user?->currentAccessToken()?->delete();
        $token = $user->createToken('wird_mobile_token')->plainTextToken;

        return response()->json([
            'status' => true,
            'message' => 'تم تجديد التوكن بنجاح',
            'data' => [
                'token' => $token,
            ],
        ]);
    }
}
