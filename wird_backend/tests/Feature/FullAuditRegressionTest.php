<?php

namespace Tests\Feature;

use App\Http\Controllers\Api\V1\QuranTranscriptionController;
use App\Models\Khatmah;
use App\Models\User;
use App\Models\UserCustomAudio;
use App\Models\Wird;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\Cache;
use Illuminate\Support\Facades\Http;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class FullAuditRegressionTest extends TestCase
{
    use RefreshDatabase;

    public function test_activating_completed_khatmah_returns_422_instead_of_500(): void
    {
        $user = User::factory()->create();
        Sanctum::actingAs($user);

        $khatmah = Khatmah::create([
            'user_id' => $user->id,
            'title' => 'ختمة مكتملة',
            'target_days' => 30,
            'start_page' => 1,
            'current_page' => 604,
            'daily_target_pages' => 21,
            'start_date' => now()->toDateString(),
            'expected_end_date' => now()->addDays(29)->toDateString(),
            'is_completed' => true,
            'is_active' => false,
            'bonus_pages' => 0,
        ]);

        $this->postJson("/api/v1/khatmahs/{$khatmah->id}/activate")
            ->assertStatus(422)
            ->assertJsonPath('status', false);
    }

    public function test_quran_transcribe_quota_uses_utc_and_cannot_be_bypassed_by_timezone_change(): void
    {
        config(['services.groq.api_key' => 'test-groq-key']);
        Http::fake([
            'https://api.groq.com/*' => Http::response(['text' => 'بسم الله'], 200),
        ]);

        $user = User::factory()->create(['timezone' => 'Africa/Cairo']);
        Sanctum::actingAs($user);

        $utcDate = now('UTC')->toDateString();
        Cache::put("quran_transcribe_quota:u:{$user->id}:{$utcDate}", QuranTranscriptionController::DAILY_QUOTA_PER_USER, now('UTC')->endOfDay());

        // Attempt to bypass quota by shifting user timezone to UTC+14
        $this->putJson('/api/v1/auth/settings', ['timezone' => 'Pacific/Kiritimati'])->assertOk();

        $audio = UploadedFile::fake()->create('recitation.wav', 10, 'audio/wav');
        $this->postJson('/api/v1/quran/transcribe', ['file' => $audio])
            ->assertStatus(429)
            ->assertJsonPath('status', false);
    }

    public function test_prayer_settings_rejects_audio_url_path_traversal_and_cross_user_audio_ids(): void
    {
        config(['app.url' => 'https://wird.ordrna.com']);

        $userA = User::factory()->create();
        $userB = User::factory()->create();

        $audioB = UserCustomAudio::create([
            'user_id' => $userB->id,
            'category' => 'azan',
            'display_name' => 'User B Audio',
            'file_path' => "prayer_audio/{$userB->id}/test.mp3",
            'public_url' => 'https://wird.ordrna.com/api/v1/custom-audios/1/stream',
        ]);

        Sanctum::actingAs($userA);

        // Path traversal attempt
        $this->putJson('/api/v1/prayer/settings', [
            'custom_azan_url' => "https://wird.ordrna.com/storage/prayer_audio/{$userA->id}/../{$userB->id}/test.mp3",
        ])->assertStatus(422)->assertJsonValidationErrors(['custom_azan_url']);

        // Cross-user custom audio ID attempt
        $this->putJson('/api/v1/prayer/settings', [
            'custom_azan_url' => "https://wird.ordrna.com/api/v1/custom-audios/{$audioB->id}/stream",
        ])->assertStatus(422)->assertJsonValidationErrors(['custom_azan_url']);
    }

    public function test_protection_controller_accepts_flutter_temptation_app_models_with_arrays_and_preserves_omitted_fields(): void
    {
        $user = User::factory()->create();
        Sanctum::actingAs($user);

        $temptationApps = [
            [
                'packageName' => 'com.instagram.android',
                'appName' => 'Instagram',
                'associatedDomains' => ['instagram.com', 'instagr.am'],
                'associatedKeywords' => ['reels', 'explore'],
                'isBlocked' => true,
            ],
        ];

        $this->putJson('/api/v1/protection/settings', [
            'temptation_apps' => $temptationApps,
            'custom_websites' => ['example.com'],
        ])->assertOk()
            ->assertJsonPath('status', true)
            ->assertJsonPath('data.temptation_apps.0.packageName', 'com.instagram.android');

        // Partial syncProtection must NOT wipe previously saved custom_websites
        $this->postJson('/api/v1/protection/sync', [
            'settings' => [
                'is_web_protection_enabled' => true,
            ],
        ])->assertOk()
            ->assertJsonPath('data.custom_websites.0', 'example.com');
    }

    public function test_wird_update_ignores_null_for_non_nullable_columns_and_wraps_page_604(): void
    {
        $user = User::factory()->create();
        Sanctum::actingAs($user);

        $wird = Wird::create([
            'user_id' => $user->id,
            'title' => 'ورد القرآن',
            'type' => 'quran',
            'target_units' => 5,
            'current_page' => 600,
            'is_active' => true,
        ]);

        // Passing nulls for NOT NULL columns must NOT crash with 500
        $this->putJson("/api/v1/wirds/{$wird->id}", [
            'title' => 'ورد القرآن المحدث',
            'target_units' => null,
            'frequency' => null,
            'is_active' => null,
        ])->assertOk()
            ->assertJsonPath('data.title', 'ورد القرآن المحدث')
            ->assertJsonPath('data.target_units', 5);

        // Logging page 604 wraps recurring Quran wird back to page 1
        $this->postJson("/api/v1/wirds/{$wird->id}/progress", [
            'from_page' => 600,
            'to_page' => 604,
        ])->assertOk()
            ->assertJsonPath('data.next_start_page', 1)
            ->assertJsonPath('data.wird.current_page', 1);
    }

    public function test_sync_accepts_numeric_client_id_and_invalidates_analytics_cache_on_direct_writes(): void
    {
        $user = User::factory()->create(['timezone' => 'UTC']);
        Sanctum::actingAs($user);

        // Prime analytics cache (0 wirds)
        $this->getJson('/api/v1/analytics/dashboard')
            ->assertOk()
            ->assertJsonPath('data.today.wirds_total', 0)
            ->assertJsonPath('data.today.tasbih_count', 0);

        // Direct online wird creation & tasbih sync MUST invalidate analytics cache immediately
        $this->postJson('/api/v1/wirds', [
            'title' => 'ورد مباشر',
            'type' => 'quran',
            'fixed_time' => '09:00',
        ])->assertStatus(201);

        $this->postJson('/api/v1/tasbih/sync', [
            'count' => 100,
        ])->assertOk();

        $this->getJson('/api/v1/analytics/dashboard')
            ->assertOk()
            ->assertJsonPath('data.today.wirds_total', 1)
            ->assertJsonPath('data.today.tasbih_count', 100);

        // Offline sync with legacy integer client_id must succeed (not 422)
        $this->postJson('/api/v1/sync', [
            'created_wirds' => [
                [
                    'client_id' => -123456,
                    'title' => 'ورد بدون إنترنت',
                    'type' => 'reading',
                    'fixed_time' => '14:00',
                ],
            ],
        ])->assertOk()
            ->assertJsonPath('synced.created_wirds', 1);
    }

    public function test_hifz_plan_rejects_ayah_exceeding_surah_length(): void
    {
        $user = User::factory()->create();
        Sanctum::actingAs($user);

        // Surah Al-Kawthar (108) only has 3 ayahs
        $this->postJson('/api/v1/hifz/plans', [
            'surah_number' => 108,
            'surah_name' => 'الكوثر',
            'start_ayah' => 1,
            'end_ayah' => 10,
        ])->assertStatus(422)
            ->assertJsonValidationErrors(['end_ayah']);
    }

    public function test_web_csp_removes_unsafe_inline_from_script_src(): void
    {
        $response = $this->get('/delete-account');
        $response->assertOk();
        $csp = (string) $response->headers->get('Content-Security-Policy');
        $this->assertStringContainsString("script-src 'self'", $csp);
        $this->assertStringNotContainsString("script-src 'self' 'unsafe-inline'", $csp);
    }

    public function test_google_linked_user_cannot_change_email(): void
    {
        $user = User::factory()->create(['email' => 'google.user@example.com']);
        $user->forceFill(['google_sub' => 'google-sub-999'])->save();
        Sanctum::actingAs($user);

        $this->putJson('/api/v1/auth/profile', [
            'name' => 'Updated Name',
            'email' => 'hijacked@example.com',
        ])->assertStatus(422)
            ->assertJsonValidationErrors(['email']);
    }
}
