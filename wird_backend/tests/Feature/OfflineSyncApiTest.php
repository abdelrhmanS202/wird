<?php

namespace Tests\Feature;

use App\Models\DailySpiritualAudit;
use App\Models\User;
use App\Models\Wird;
use App\Models\WirdLog;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class OfflineSyncApiTest extends TestCase
{
    use RefreshDatabase;

    public function test_empty_sync_succeeds_for_backward_compatibility(): void
    {
        $user = User::factory()->create();
        Sanctum::actingAs($user);

        $response = $this->postJson('/api/v1/sync', []);
        $response->assertStatus(200)
            ->assertJsonPath('status', true)
            ->assertJsonPath('message', 'تمت المزامنة بنجاح وتحديث كافة البيانات غير المتصلة')
            ->assertJsonPath('synced.wird_logs', 0);
    }

    public function test_offline_sync_processes_batch_wirds_and_audits(): void
    {
        $user = User::factory()->create(['timezone' => 'Africa/Cairo']);
        Sanctum::actingAs($user);

        $wird = Wird::create([
            'user_id' => $user->id,
            'title' => 'ورد القرآن أوفلاين',
            'type' => 'quran',
            'target_units' => 5,
            'current_page' => 1,
            'is_active' => true,
        ]);

        $batchPayload = [
            'wird_logs' => [
                [
                    'wird_id' => $wird->id,
                    'from_page' => 1,
                    'to_page' => 5,
                    'notes' => 'قراءة قطار الصباح بدون إنترنت',
                ],
            ],
            'khatmah_progress' => [
                [
                    'from_page' => 1,
                    'to_page' => 20,
                    'notes' => 'ختمة أوفلاين',
                ],
            ],
            'audits' => [
                [
                    'audit_date' => $user->userDateString(),
                    'prayers_completed' => true,
                    'wird_completed' => true,
                    'witr_completed' => true,
                ],
            ],
        ];

        $response = $this->postJson('/api/v1/sync', $batchPayload);

        $response->assertStatus(200)
            ->assertJsonPath('status', true)
            ->assertJsonPath('synced.wird_logs', 1)
            ->assertJsonPath('synced.khatmah_progress', 1)
            ->assertJsonPath('synced.audits', 1);

        // Verify database state updated
        $this->assertDatabaseHas('wird_logs', [
            'user_id' => $user->id,
            'wird_id' => $wird->id,
            'from_page' => 1,
            'to_page' => 5,
        ]);

        $this->assertDatabaseHas('daily_spiritual_audits', [
            'user_id' => $user->id,
            'audit_date' => $user->userDateString(),
            'prayers_completed' => 1,
            'witr_completed' => 1,
        ]);

        $wird->refresh();
        $this->assertEquals(6, $wird->current_page);
    }
}
