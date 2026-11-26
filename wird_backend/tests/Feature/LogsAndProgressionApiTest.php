<?php

namespace Tests\Feature;

use App\Models\Khatmah;
use App\Models\User;
use App\Models\Wird;
use App\Models\WirdLog;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class LogsAndProgressionApiTest extends TestCase
{
    use RefreshDatabase;

    public function test_wird_multiple_logs_in_same_day_accumulate_without_overwriting(): void
    {
        $user = User::factory()->create();
        Sanctum::actingAs($user);

        $wird = Wird::create([
            'user_id' => $user->id,
            'title' => 'ورد التفسير والتدبر',
            'type' => 'reading',
            'target_units' => 10,
            'current_page' => 1,
            'is_active' => true,
        ]);

        // Session 1: morning session (read pages 1 to 5 = 5 pages)
        $session1 = $this->postJson("/api/v1/wirds/{$wird->id}/progress", [
            'from_page' => 1,
            'to_page' => 5,
            'notes' => 'جلسة الصباح',
        ]);

        $session1->assertStatus(200)
            ->assertJsonPath('status', true)
            ->assertJsonPath('data.pages_read', 5)
            ->assertJsonPath('data.bonus_units', 0);

        // Session 2: evening session (read pages 6 to 15 = 10 pages)
        // Total today is now 15 pages (Target is 10, so 5 bonus units!)
        $session2 = $this->postJson("/api/v1/wirds/{$wird->id}/progress", [
            'from_page' => 6,
            'to_page' => 15,
            'notes' => 'جلسة المساء',
        ]);

        $session2->assertStatus(200)
            ->assertJsonPath('status', true)
            ->assertJsonPath('data.pages_read', 10)
            ->assertJsonPath('data.bonus_units', 5);

        // Verify BOTH sessions are saved in DB, morning session was NOT overwritten
        $logs = WirdLog::where('user_id', $user->id)->where('wird_id', $wird->id)->get();
        $this->assertCount(2, $logs);

        $this->assertEquals(1, $logs[0]->from_page);
        $this->assertEquals(5, $logs[0]->to_page);

        $this->assertEquals(6, $logs[1]->from_page);
        $this->assertEquals(15, $logs[1]->to_page);
    }

    public function test_khatmah_cannot_jump_backwards(): void
    {
        $user = User::factory()->create();
        Sanctum::actingAs($user);

        // User advances khatmah to page 50
        $this->postJson('/api/v1/khatmahs/progress', [
            'from_page' => 1,
            'to_page' => 50,
        ])->assertStatus(200);

        $khatmah = Khatmah::where('user_id', $user->id)->first();
        $this->assertEquals(51, $khatmah->current_page);

        // Now user maliciously or erroneously attempts to log page 1 to 10
        $backwardsResponse = $this->postJson('/api/v1/khatmahs/progress', [
            'from_page' => 1,
            'to_page' => 10,
        ]);

        $backwardsResponse->assertStatus(422)
            ->assertJsonPath('status', false);

        // Ensure progress was not reverted
        $khatmah->refresh();
        $this->assertEquals(51, $khatmah->current_page);
    }

    public function test_can_fetch_wirds_logs_and_khatmahs_logs_with_pagination(): void
    {
        $user = User::factory()->create();
        Sanctum::actingAs($user);

        $wird = Wird::create([
            'user_id' => $user->id,
            'title' => 'ورد الأحاديث',
            'type' => 'hadith',
            'is_active' => true,
        ]);

        WirdLog::create([
            'user_id' => $user->id,
            'wird_id' => $wird->id,
            'log_date' => now()->toDateString(),
            'actual_units' => 3,
        ]);

        $khatmah = Khatmah::create([
            'user_id' => $user->id,
            'title' => 'ختمة الفجر',
            'start_date' => now(),
            'expected_end_date' => now()->addDays(30),
            'start_page' => 1,
            'current_page' => 20,
            'daily_target_pages' => 20,
            'is_active' => true,
        ]);

        WirdLog::create([
            'user_id' => $user->id,
            'khatmah_id' => $khatmah->id,
            'log_date' => now()->toDateString(),
            'from_page' => 1,
            'to_page' => 20,
            'actual_units' => 20,
        ]);

        // Test wird logs endpoint
        $wirdLogsRes = $this->getJson('/api/v1/wirds/logs');
        $wirdLogsRes->assertStatus(200)
            ->assertJsonPath('status', true)
            ->assertJsonStructure(['data', 'pagination']);

        // Test khatmah logs endpoint
        $khatmahLogsRes = $this->getJson('/api/v1/khatmahs/logs');
        $khatmahLogsRes->assertStatus(200)
            ->assertJsonPath('status', true)
            ->assertJsonStructure(['data', 'pagination'])
            ->assertJsonCount(1, 'data');
    }
}
