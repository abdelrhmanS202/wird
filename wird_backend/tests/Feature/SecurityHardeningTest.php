<?php

namespace Tests\Feature;

use App\Models\HifzPlan;
use App\Models\Khatmah;
use App\Models\User;
use App\Models\Wird;
use App\Models\WirdLog;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\Http;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class SecurityHardeningTest extends TestCase
{
    use RefreshDatabase;

    public function test_registration_requires_minimum_eight_character_password(): void
    {
        $response = $this->postJson('/api/v1/auth/register', [
            'name' => 'اختبار الأمان',
            'email' => 'sec@example.com',
            'password' => '123456', // only 6 characters, should fail
        ]);

        $response->assertStatus(422)
            ->assertJsonValidationErrors(['password']);
    }

    public function test_google_login_rejects_untrusted_issuer(): void
    {
        config(['services.google.client_id' => 'wird-official-client-id.apps.googleusercontent.com']);

        Http::fake([
            'https://oauth2.googleapis.com/tokeninfo*' => Http::response([
                'iss' => 'https://evil.example.com',
                'email' => 'victim@example.com',
                'email_verified' => 'true',
                'aud' => 'wird-official-client-id.apps.googleusercontent.com',
                'sub' => 'google-sub-1',
            ], 200),
        ]);

        $response = $this->postJson('/api/v1/auth/google', [
            'id_token' => 'attacker_token_wrong_issuer',
        ]);

        $response->assertStatus(401)
            ->assertJsonPath('status', false)
            ->assertJsonPath('message', 'مصدر رمز التحقق من جوجل غير موثوق');
    }

    public function test_google_login_rejects_untrusted_audience(): void
    {
        config(['services.google.client_id' => 'wird-official-client-id.apps.googleusercontent.com']);

        Http::fake([
            'https://oauth2.googleapis.com/tokeninfo*' => Http::response([
                'iss' => 'https://accounts.google.com',
                'email' => 'victim@example.com',
                'email_verified' => 'true',
                'aud' => 'attacker-malicious-app-id.apps.googleusercontent.com', // Wrong Audience!
                'sub' => 'google-sub-2',
                'name' => 'Victim User',
            ], 200),
        ]);

        $response = $this->postJson('/api/v1/auth/google', [
            'id_token' => 'attacker_token_for_different_app',
        ]);

        $response->assertStatus(401)
            ->assertJsonPath('status', false)
            ->assertJsonPath('message', 'رمز التحقق غير مخصص لهذا التطبيق');
    }

    public function test_google_login_rejects_unverified_email(): void
    {
        config(['services.google.client_id' => 'wird-official-client-id.apps.googleusercontent.com']);

        Http::fake([
            'https://oauth2.googleapis.com/tokeninfo*' => Http::response([
                'iss' => 'https://accounts.google.com',
                'email' => 'unverified@example.com',
                'email_verified' => 'false',
                'aud' => 'wird-official-client-id.apps.googleusercontent.com',
                'sub' => 'google-sub-3',
            ], 200),
        ]);

        $response = $this->postJson('/api/v1/auth/google', [
            'id_token' => 'some_token',
        ]);

        $response->assertStatus(401)
            ->assertJsonPath('status', false)
            ->assertJsonPath('message', 'البريد الإلكتروني لحساب جوجل غير مؤكد');
    }

    public function test_quran_transcribe_requires_authentication_and_validates_audio_mime(): void
    {
        // Unauthenticated request must be rejected (401)
        $this->postJson('/api/v1/quran/transcribe')
            ->assertStatus(401);

        // Authenticated request with non-audio file must fail validation (422)
        $user = User::factory()->create();
        Sanctum::actingAs($user);

        $fakePhp = UploadedFile::fake()->create('evil.php', 10, 'application/x-httpd-php');
        $this->postJson('/api/v1/quran/transcribe', [
            'file' => $fakePhp,
        ])->assertStatus(422)
            ->assertJsonValidationErrors(['file']);
    }

    public function test_account_deletion_force_deletes_soft_deleted_records(): void
    {
        $user = User::factory()->create();
        Sanctum::actingAs($user);

        $wird = Wird::create([
            'user_id' => $user->id,
            'title' => 'ورد محذوف',
            'type' => 'quran',
            'is_active' => true,
        ]);
        $wird->delete(); // soft delete

        $khatmah = Khatmah::create([
            'user_id' => $user->id,
            'title' => 'ختمة محذوفة',
            'target_days' => 30,
            'start_page' => 1,
            'current_page' => 1,
            'daily_target_pages' => 21,
            'start_date' => now()->toDateString(),
            'expected_end_date' => now()->addDays(30)->toDateString(),
            'is_completed' => false,
            'is_active' => false,
            'bonus_pages' => 0,
        ]);
        $khatmah->delete(); // soft delete

        $hifz = HifzPlan::create([
            'user_id' => $user->id,
            'title' => 'حفظ محذوف',
            'surah_number' => 1,
            'surah_name' => 'الفاتحة',
            'start_ayah' => 1,
            'end_ayah' => 7,
            'target_repeats' => 5,
            'completed_repeats' => 0,
            'selected_sheikh_id' => 'minshawy',
            'echo_pause_enabled' => true,
            'echo_pause_seconds' => 3,
            'status' => 'in_progress',
            'mastery_score' => 0,
            'is_active' => false,
        ]);
        $hifz->delete(); // soft delete

        $this->deleteJson('/api/v1/auth/account', [
            'current_password' => 'password',
        ])
            ->assertOk()
            ->assertJsonPath('status', true);

        $this->assertDatabaseMissing('users', ['id' => $user->id]);
        $this->assertDatabaseMissing('wirds', ['id' => $wird->id]);
        $this->assertDatabaseMissing('khatmahs', ['id' => $khatmah->id]);
        $this->assertDatabaseMissing('hifz_plans', ['id' => $hifz->id]);
    }

    public function test_non_numeric_route_id_returns_404_and_security_headers_are_set(): void
    {
        $user = User::factory()->create();
        Sanctum::actingAs($user);

        $response = $this->deleteJson('/api/v1/khatmahs/not-a-number');
        $response->assertStatus(404)
            ->assertJsonPath('status', false);

        $wirds = $this->getJson('/api/v1/wirds');
        $wirds->assertOk()
            ->assertHeader('X-Content-Type-Options', 'nosniff')
            ->assertHeader('X-Frame-Options', 'DENY')
            ->assertHeader('Cache-Control', 'no-store, private');
    }

    public function test_analytics_supports_streaks_longer_than_60_days_and_caps_today_completed_to_active_wirds(): void
    {
        $user = User::factory()->create(['timezone' => 'Africa/Cairo']);
        Sanctum::actingAs($user);

        $activeWird = Wird::create([
            'user_id' => $user->id,
            'title' => 'ورد القرآن',
            'type' => 'quran',
            'is_active' => true,
        ]);
        $deletedWird = Wird::create([
            'user_id' => $user->id,
            'title' => 'ورد قديم',
            'type' => 'reading',
            'is_active' => false,
        ]);

        $today = $user->userToday();
        // Create 68 consecutive days of logs
        for ($i = 0; $i < 68; $i++) {
            WirdLog::create([
                'user_id' => $user->id,
                'wird_id' => $activeWird->id,
                'log_date' => $today->copy()->subDays($i)->toDateString(),
                'actual_units' => 2,
                'bonus_units' => 0,
            ]);
        }
        // Also log the inactive wird today to verify wirds_completed never exceeds wirds_total
        WirdLog::create([
            'user_id' => $user->id,
            'wird_id' => $deletedWird->id,
            'log_date' => $today->toDateString(),
            'actual_units' => 1,
            'bonus_units' => 0,
        ]);

        $response = $this->getJson('/api/v1/analytics/dashboard');
        $response->assertOk()
            ->assertJsonPath('data.streak_days', 68)
            ->assertJsonPath('data.today.wirds_total', 1)
            ->assertJsonPath('data.today.wirds_completed', 1);
    }

    public function test_google_login_persists_email_verified_at_and_blocks_cross_account_sub_collision(): void
    {
        config(['services.google.client_id' => 'wird-official-client-id.apps.googleusercontent.com']);

        Http::fake([
            'https://oauth2.googleapis.com/tokeninfo*token_a*' => Http::response([
                'iss' => 'https://accounts.google.com',
                'email' => 'shared@example.com',
                'email_verified' => 'true',
                'aud' => 'wird-official-client-id.apps.googleusercontent.com',
                'sub' => 'google-sub-A',
                'name' => 'User A',
            ], 200),
            'https://oauth2.googleapis.com/tokeninfo*token_b*' => Http::response([
                'iss' => 'https://accounts.google.com',
                'email' => 'shared@example.com',
                'email_verified' => 'true',
                'aud' => 'wird-official-client-id.apps.googleusercontent.com',
                'sub' => 'google-sub-B',
                'name' => 'User B',
            ], 200),
        ]);

        $resA = $this->postJson('/api/v1/auth/google', ['id_token' => 'token_a']);
        $resA->assertOk()->assertJsonPath('status', true);

        $userA = User::where('email', 'shared@example.com')->firstOrFail();
        $this->assertNotNull($userA->email_verified_at);
        $this->assertEquals('google-sub-A', $userA->google_sub);

        // Second Google account with different sub trying to claim same email must get 409 Conflict
        $resB = $this->postJson('/api/v1/auth/google', ['id_token' => 'token_b']);
        $resB->assertStatus(409)->assertJsonPath('status', false);
    }

    public function test_null_fields_and_query_arrays_do_not_cause_500_errors(): void
    {
        $user = User::factory()->create();
        Sanctum::actingAs($user);

        $this->putJson('/api/v1/auth/settings', [
            'locale' => null,
            'theme_mode' => null,
            'notifications_enabled' => null,
        ])->assertOk()->assertJsonPath('status', true);

        $this->putJson('/api/v1/prayer/settings', [
            'azan_enabled' => null,
            'city' => null,
            'ring_on_silent' => null,
        ])->assertOk()->assertJsonPath('status', true);

        $this->putJson('/api/v1/protection/settings', [
            'is_web_protection_enabled' => null,
            'preferred_dns_provider' => null,
            'temptation_apps' => [
                ['id' => 'app_1', 'name' => 'Test', 'packageName' => 'com.example.test'],
            ],
        ])->assertOk()->assertJsonPath('status', true);

        // Query array parameters must be rejected cleanly with 422, not 500
        $this->getJson('/api/v1/wirds/logs?wird_id[]=1')->assertStatus(422);
        $this->getJson('/api/v1/custom-audios?category[]=azan')->assertStatus(422);
    }

    public function test_nine_question_audit_and_sync_idempotency(): void
    {
        $user = User::factory()->create();
        Sanctum::actingAs($user);

        foreach (['sunnah', 'charity', 'family', 'forgiveness'] as $q) {
            $this->postJson('/api/v1/audit/toggle', [
                'question_id' => $q,
                'status' => true,
            ])->assertOk()->assertJsonPath("data.{$q}_completed", true);
        }

        $payload = [
            'created_wirds' => [
                ['client_id' => 'tmp_1', 'title' => 'ورد أوفلاين', 'type' => 'custom'],
            ],
            'protection_events' => [
                [
                    'client_event_id' => 'evt-unique-001',
                    'event_type' => 'blocked_site',
                    'target' => 'bad.example',
                    'was_blocked' => true,
                ],
            ],
        ];

        $first = $this->postJson('/api/v1/sync', $payload)->assertOk();
        $this->assertNotEmpty($first->json('client_id_map.tmp_1'));

        // Replaying the exact same protection event must not duplicate it
        $this->postJson('/api/v1/sync', $payload)->assertOk();
        $this->assertDatabaseCount('protection_events', 1);
    }
}
