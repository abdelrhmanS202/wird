<?php

namespace Tests\Feature;

use App\Models\DailySpiritualAudit;
use App\Models\User;
use App\Models\Wird;
use App\Models\WirdLog;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class DailySpiritualAuditApiTest extends TestCase
{
    use RefreshDatabase;

    public function test_unauthenticated_cannot_access_audit(): void
    {
        $this->getJson('/api/v1/audit/today')->assertStatus(401);
        $this->postJson('/api/v1/audit/toggle', ['question_id' => 'prayers'])->assertStatus(401);
    }

    public function test_can_get_today_audit_and_auto_sync_with_wird_log(): void
    {
        $user = User::factory()->create(['timezone' => 'Africa/Cairo']);
        Sanctum::actingAs($user);

        // First check: no wird logged yet
        $response = $this->getJson('/api/v1/audit/today');
        $response->assertStatus(200)
            ->assertJsonPath('status', true)
            ->assertJsonPath('data.wird_completed', false);

        // Now user reads their wird today
        $wird = Wird::create([
            'user_id' => $user->id,
            'title' => 'ورد القرآن الكريم',
            'type' => 'quran',
            'is_active' => true,
        ]);

        WirdLog::create([
            'user_id' => $user->id,
            'wird_id' => $wird->id,
            'log_date' => $user->userDateString(),
            'actual_units' => 5,
        ]);

        // Next fetch of today's audit should automatically recognize wird completion
        $syncedResponse = $this->getJson('/api/v1/audit/today');
        $syncedResponse->assertStatus(200)
            ->assertJsonPath('data.wird_completed', true)
            ->assertJsonPath('data.wird_completion_source', 'daily_wird');
    }

    public function test_can_toggle_questions_and_record_notes(): void
    {
        $user = User::factory()->create();
        Sanctum::actingAs($user);

        // Toggle prayers to completed
        $togglePrayers = $this->postJson('/api/v1/audit/toggle', [
            'question_id' => 'prayers',
            'status' => true,
        ]);

        $togglePrayers->assertStatus(200)
            ->assertJsonPath('status', true)
            ->assertJsonPath('data.prayers_completed', true);

        // Toggle gaze guarding with notes
        $toggleGaze = $this->postJson('/api/v1/audit/toggle', [
            'question_id' => 'gaze',
            'status' => true,
            'notes' => 'الحمد لله حفظت بصري ولساني اليوم',
        ]);

        $toggleGaze->assertStatus(200)
            ->assertJsonPath('data.gaze_completed', true)
            ->assertJsonPath('data.notes', 'الحمد لله حفظت بصري ولساني اليوم');
    }

    public function test_can_view_audit_history(): void
    {
        $user = User::factory()->create();
        Sanctum::actingAs($user);

        DailySpiritualAudit::create([
            'user_id' => $user->id,
            'audit_date' => now()->subDay()->toDateString(),
            'prayers_completed' => true,
            'wird_completed' => true,
        ]);

        DailySpiritualAudit::create([
            'user_id' => $user->id,
            'audit_date' => now()->toDateString(),
            'prayers_completed' => true,
        ]);

        $historyResponse = $this->getJson('/api/v1/audit/history?limit=10');
        $historyResponse->assertStatus(200)
            ->assertJsonPath('status', true)
            ->assertJsonCount(2, 'data');
    }
}
