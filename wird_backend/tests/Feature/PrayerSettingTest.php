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
            ->assertJsonPath('data.azan_voice', 'makkah')
            ->assertJsonPath('data.pre_prayer_sound', 'takbeer_gentle')
            ->assertJsonPath('data.ring_on_silent', true)
            ->assertJsonPath('data.flip_to_silence', true);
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
