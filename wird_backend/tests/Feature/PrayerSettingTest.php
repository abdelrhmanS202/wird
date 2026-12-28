<?php

namespace Tests\Feature;

use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\Storage;
use Tests\TestCase;

class PrayerSettingTest extends TestCase
{
    use RefreshDatabase;

    public function test_authenticated_user_gets_default_prayer_settings(): void
    {
        $user = User::factory()->create();

        $response = $this->actingAs($user, 'sanctum')
            ->getJson('/api/v1/prayer/settings');

        $response->assertOk()
            ->assertJsonPath('status', true)
            ->assertJsonPath('data.azan_voice', 'naqshbandi')
            ->assertJsonPath('data.pre_prayer_sound', 'takbeer_gentle')
            ->assertJsonPath('data.ring_on_silent', false)
            ->assertJsonPath('data.flip_to_silence', true)
            ->assertJsonPath('data.azan_enabled_prayers.fajr', true)
            ->assertJsonPath('data.azan_enabled_prayers.isha', true)
            ->assertJsonPath('data.general_dhikr_enabled', false)
            ->assertJsonPath('data.general_dhikr_quiet_start', '22:00')
            ->assertJsonPath('data.general_dhikr_friday_enabled', true)
            ->assertJsonPath('data.general_dhikr_friday_thursday_night', true)
            ->assertJsonPath('data.general_dhikr_friday_sound_id', 'yaaimsale');
    }

    public function test_user_can_save_per_prayer_azan_and_friday_dhikr_settings(): void
    {
        $user = User::factory()->create();

        $this->actingAs($user, 'sanctum')
            ->putJson('/api/v1/prayer/settings', [
                'azan_enabled_prayers' => [
                    'fajr' => false,
                    'dhuhr' => true,
                    'asr' => true,
                    'maghrib' => true,
                    'isha' => false,
                ],
                'general_dhikr_enabled' => true,
                'general_dhikr_quiet_start' => '21:30',
                'general_dhikr_quiet_end' => '04:30',
                'general_dhikr_friday_enabled' => true,
                'general_dhikr_friday_thursday_night' => false,
                'general_dhikr_friday_interval_minutes' => 120,
                'general_dhikr_friday_sound_id' => 'alafasy_salawat',
                'mushaf_bookmark_page' => 255,
                'sunnah_monday_thursday_enabled' => true,
                'sunnah_white_days_enabled' => false,
                'sunnah_suhoor_minutes_before_fajr' => 60,
                'sunnah_evening_reminder_time' => '20:30',
                'khatmah_daily_reminder_enabled' => true,
                'wird_overdue_reminder_enabled' => false,
                'hadith_treasures_daily_enabled' => true,
                'hadith_treasures_sunrise_sunset_enabled' => false,
                'hadith_treasures_daily_time' => '16:00',
                'hadith_treasures_selected_ids' => ['sunnah_100_sunrise_sunset', 'subhanallah_100'],
            ])
            ->assertOk()
            ->assertJsonPath('data.azan_enabled_prayers.fajr', false)
            ->assertJsonPath('data.azan_enabled_prayers.dhuhr', true)
            ->assertJsonPath('data.azan_enabled_prayers.isha', false)
            ->assertJsonPath('data.general_dhikr_enabled', true)
            ->assertJsonPath('data.general_dhikr_quiet_start', '21:30')
            ->assertJsonPath('data.general_dhikr_quiet_end', '04:30')
            ->assertJsonPath('data.general_dhikr_friday_thursday_night', false)
            ->assertJsonPath('data.general_dhikr_friday_interval_minutes', 120)
            ->assertJsonPath('data.general_dhikr_friday_sound_id', 'alafasy_salawat')
            ->assertJsonPath('data.mushaf_bookmark_page', 255)
            ->assertJsonPath('data.sunnah_white_days_enabled', false)
            ->assertJsonPath('data.sunnah_suhoor_minutes_before_fajr', 60)
            ->assertJsonPath('data.sunnah_evening_reminder_time', '20:30')
            ->assertJsonPath('data.wird_overdue_reminder_enabled', false)
            ->assertJsonPath('data.hadith_treasures_sunrise_sunset_enabled', false)
            ->assertJsonPath('data.hadith_treasures_daily_time', '16:00')
            ->assertJsonPath('data.hadith_treasures_selected_ids.0', 'sunnah_100_sunrise_sunset');
    }

    public function test_each_user_saves_and_retrieves_independent_prayer_settings(): void
    {
        $userA = User::factory()->create();
        $userB = User::factory()->create();

        $this->actingAs($userA, 'sanctum')
            ->putJson('/api/v1/prayer/settings', [
                'azan_voice' => 'refaat',
                'pre_prayer_sound' => 'athan_makkah_short',
                'ring_on_silent' => true,
                'flip_to_silence' => true,
                'city' => 'القاهرة',
            ])
            ->assertOk()
            ->assertJsonPath('data.azan_voice', 'refaat')
            ->assertJsonPath('data.pre_prayer_sound', 'athan_makkah_short');

        $this->actingAs($userB, 'sanctum')
            ->putJson('/api/v1/prayer/settings', [
                'azan_voice' => 'alafasy',
                'pre_prayer_sound' => 'wudu_water',
                'ring_on_silent' => false,
            ])
            ->assertOk()
            ->assertJsonPath('data.azan_voice', 'alafasy')
            ->assertJsonPath('data.ring_on_silent', false);

        // Verify userA's selection remained isolated
        $this->actingAs($userA, 'sanctum')
            ->getJson('/api/v1/prayer/settings')
            ->assertOk()
            ->assertJsonPath('data.azan_voice', 'refaat')
            ->assertJsonPath('data.pre_prayer_sound', 'athan_makkah_short')
            ->assertJsonPath('data.city', 'القاهرة');
    }

    public function test_user_can_upload_custom_azan_and_pre_prayer_audio(): void
    {
        Storage::fake('public');
        $user = User::factory()->create();

        $fakeMp3 = UploadedFile::fake()->create('my_azan.mp3', 120, 'audio/mpeg');

        $response = $this->actingAs($user, 'sanctum')
            ->postJson('/api/v1/prayer/custom-audio', [
                'slot' => 'azan',
                'display_name' => 'أذان المسجد القريب',
                'audio' => $fakeMp3,
            ]);

        $response->assertOk()
            ->assertJsonPath('status', true)
            ->assertJsonPath('data.azan_voice', 'custom')
            ->assertJsonPath('data.custom_azan_name', 'أذان المسجد القريب');

        $this->assertNotEmpty($response->json('data.custom_azan_url'));
    }
}
