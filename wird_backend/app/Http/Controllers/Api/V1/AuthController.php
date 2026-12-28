<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Http\Requests\Auth\LoginRequest;
use App\Http\Requests\Auth\RegisterRequest;
use App\Http\Resources\UserResource;
use App\Models\User;
use App\Services\AccountPurgeService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Hash;
use Illuminate\Support\Facades\Http;
use Illuminate\Support\Str;
use Illuminate\Validation\ValidationException;

class AuthController extends Controller
{
    public function __construct(
        private readonly AccountPurgeService $accountPurgeService
    ) {}

    private function pruneUserTokens(User $user): void
    {
        DB::transaction(function () use ($user) {
            User::where('id', $user->id)->lockForUpdate()->first();
            $tokenCount = $user->tokens()->count();
            if ($tokenCount >= 5) {
                $ids = $user->tokens()
                    ->orderBy('created_at', 'asc')
                    ->limit($tokenCount - 4)
                    ->pluck('id');
                if ($ids->isNotEmpty()) {
                    $user->tokens()->whereIn('id', $ids)->delete();
                }
            }
        });
    }

    public function register(RegisterRequest $request): JsonResponse
    {
        $validated = $request->validated();
        $email = strtolower(trim($validated['email']));

        $user = User::create([
            'name' => trim($validated['name']),
            'email' => $email,
            'password' => Hash::make($validated['password']),
            'locale' => 'ar',
            'theme_mode' => 'light',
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
        $email = strtolower(trim($validated['email']));

        $user = User::where('email', $email)->first();

        if (! $user || ! Hash::check($validated['password'], $user->password)) {
            throw ValidationException::withMessages([
                'email' => ['بيانات الدخول غير صحيحة.'],
            ]);
        }

        $this->pruneUserTokens($user);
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
            'name' => 'nullable|string|max:255',
            'email' => 'nullable|string|email|max:255',
            'timezone' => 'nullable|string|timezone',
        ]);

        $idToken = $validated['id_token'];
        $email = null;
        $name = null;
        $googleSub = null;

        // Secure token verification with Google OAuth
        if (app()->environment('testing') && $idToken === 'mock_google_token') {
            $email = strtolower(trim($validated['email'] ?? 'test.google@example.com'));
            $name = $validated['name'] ?? 'Google Test User';
            $googleSub = 'mock_sub_' . sha1($email);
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

                // 1. Verify issuer (iss)
                $iss = (string) ($googleData['iss'] ?? '');
                if (!in_array($iss, ['accounts.google.com', 'https://accounts.google.com'], true)) {
                    return response()->json([
                        'status' => false,
                        'message' => 'مصدر رمز التحقق من جوجل غير موثوق',
                    ], 401);
                }

                // 2. Verify audience (Client ID) unconditionally outside testing
                $expectedClientId = config('services.google.client_id');
                if (empty($expectedClientId)) {
                    return response()->json([
                        'status' => false,
                        'message' => 'خدمة تسجيل الدخول بواسطة جوجل غير مهيأة بالشكل الصحيح في الخادم',
                    ], 500);
                }
                if (!isset($googleData['aud']) || $googleData['aud'] !== $expectedClientId) {
                    return response()->json([
                        'status' => false,
                        'message' => 'رمز التحقق غير مخصص لهذا التطبيق',
                    ], 401);
                }

                // 3. Require verified email & immutable sub claim
                if (empty($googleData['email']) || empty($googleData['sub'])) {
                    return response()->json([
                        'status' => false,
                        'message' => 'تعذر التحقق من البريد الإلكتروني لحساب جوجل',
                    ], 401);
                }

                if (!filter_var($googleData['email_verified'] ?? false, FILTER_VALIDATE_BOOLEAN)) {
                    return response()->json([
                        'status' => false,
                        'message' => 'البريد الإلكتروني لحساب جوجل غير مؤكد',
                    ], 401);
                }

                $email = strtolower(trim((string) $googleData['email']));
                $googleSub = (string) $googleData['sub'];
                $name = $googleData['name'] ?? explode('@', $email)[0];
            } catch (\Throwable $e) {
                return response()->json([
                    'status' => false,
                    'message' => 'تعذر الاتصال بخدمات التحقق من جوجل، يرجى المحاولة لاحقاً',
                ], 503);
            }
        }

        $email = strtolower(trim((string) $email));
        $user = $googleSub ? User::where('google_sub', $googleSub)->first() : null;
        if (!$user) {
            $user = User::where('email', $email)->first();
        }

        if ($user) {
            if ($user->google_sub && $googleSub && $user->google_sub !== $googleSub) {
                return response()->json([
                    'status' => false,
                    'message' => 'هذا البريد الإلكتروني مرتبط بحساب جوجل آخر بالفعل.',
                ], 409);
            }

            if (!$user->google_sub) {
                if ($user->email_verified_at === null) {
                    return response()->json([
                        'status' => false,
                        'message' => 'يوجد حساب مسجل بهذا البريد الإلكتروني بالفعل. يرجى تسجيل الدخول بكلمة المرور أولاً.',
                    ], 409);
                }

                if ($googleSub) {
                    $user->google_sub = $googleSub;
                    $user->save();
                }
            }
        } else {
            $user = User::create([
                'name' => trim((string) ($name ?? explode('@', $email)[0])),
                'email' => $email,
                'password' => Hash::make(Str::random(40)),
                'locale' => 'ar',
                'theme_mode' => 'light',
                'timezone' => $validated['timezone'] ?? 'Africa/Cairo',
                'notifications_enabled' => true,
                'sound_enabled' => true,
            ]);
            $user->forceFill([
                'google_sub' => $googleSub,
                'email_verified_at' => now(),
            ])->save();
        }

        $this->pruneUserTokens($user);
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

        if (is_string($request->input('email'))) {
            $request->merge(['email' => strtolower(trim($request->input('email')))]);
        }

        $validated = $request->validate([
            'name' => 'required|string|max:255',
            'email' => 'required|string|email|max:255|unique:users,email,' . $user->id,
            'current_password' => 'nullable|string|max:128',
        ]);

        $normalizedEmail = strtolower(trim($validated['email']));
        $emailChanged = $normalizedEmail !== strtolower((string) $user->email);

        if ($emailChanged) {
            if ($user->google_sub) {
                throw ValidationException::withMessages([
                    'email' => ['لا يمكن تغيير البريد الإلكتروني لحساب مرتبط بحساب جوجل.'],
                ]);
            }
            $currentPassword = (string) ($validated['current_password'] ?? '');
            if ($currentPassword === '' || !Hash::check($currentPassword, $user->password)) {
                throw ValidationException::withMessages([
                    'current_password' => ['يرجى إدخال كلمة المرور الحالية الصحيحة لتأكيد تغيير البريد الإلكتروني.'],
                ]);
            }
            $user->email_verified_at = null;
        }

        $user->name = trim($validated['name']);
        $user->email = $normalizedEmail;
        $user->save();

        if ($emailChanged) {
            $currentTokenId = $user->currentAccessToken()?->id;
            $user->tokens()
                ->when($currentTokenId, fn ($q) => $q->where('id', '!=', $currentTokenId))
                ->delete();
        }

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

        $filtered = array_filter($validated, fn ($value) => $value !== null);
        if (!empty($filtered)) {
            $user->update($filtered);
        }

        return response()->json([
            'status' => true,
            'message' => 'تم حفظ الإعدادات بنجاح',
            'data' => new UserResource($user->fresh()),
        ]);
    }

    public function deleteAccount(Request $request): JsonResponse
    {
        $user = $request->user();

        $validated = $request->validate([
            'current_password' => 'nullable|string|max:128',
        ]);

        if (!$user->google_sub) {
            $currentPassword = (string) ($validated['current_password'] ?? '');
            if ($currentPassword === '' || !Hash::check($currentPassword, $user->password)) {
                throw ValidationException::withMessages([
                    'current_password' => ['يرجى إدخال كلمة المرور الحالية الصحيحة لتأكيد حذف الحساب.'],
                ]);
            }
        }

        $this->accountPurgeService->purge($user);

        return response()->json([
            'status' => true,
            'message' => 'تم حذف الحساب وكافة البيانات المرتبطة به نهائياً',
        ]);
    }

    public static function purgeUserAccount(User $user): void
    {
        app(AccountPurgeService::class)->purge($user);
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
        $token = DB::transaction(function () use ($user) {
            $user->currentAccessToken()?->delete();
            $this->pruneUserTokens($user);
            return $user->createToken('wird_mobile_token')->plainTextToken;
        });

        return response()->json([
            'status' => true,
            'message' => 'تم تجديد التوكن بنجاح',
            'data' => [
                'token' => $token,
            ],
        ]);
    }
}
