<?php

namespace Tests\Feature;

use App\Models\User;
use App\Models\Wird;
use App\Models\WirdLog;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class AnalyticsAndProtectionReportTest extends TestCase
{
    use RefreshDatabase;

    public function test_dashboard_returns_30_day_report_completed_pending_wirds_and_orange_warning_days(): void
    {
        $user = User::factory()->create(['timezone' => 'UTC']);
        Sanctum::actingAs($user);

        $today = $user->userToday();
        $todayStr = $today->toDateString();
        $yesterdayStr = $today->copy()->subDay()->toDateString();
        $fiveDaysAgoStr = $today->copy()->subDays(5)->toDateString();

        $quranWird = Wird::create([
            'user_id' => $user->id,
            'title' => 'ورد القرآن الكريم',
            'type' => 'quran',
            'target_units' => 5,
            'is_active' => true,
        ]);

        $adhkarWird = Wird::create([
            'user_id' => $user->id,
            'title' => 'أذكار الصباح والمساء',
            'type' => 'adhkar',
            'target_units' => 1,
            'is_active' => true,
        ]);

        // Today: completed only quranWird (adhkarWird pending)
        WirdLog::create([
            'user_id' => $user->id,
            'wird_id' => $quranWird->id,
            'log_date' => $todayStr,
            'actual_units' => 5,
        ]);

        // Yesterday: completed BOTH wirds -> goal_met
        WirdLog::create([
            'user_id' => $user->id,
            'wird_id' => $quranWird->id,
            'log_date' => $yesterdayStr,
            'actual_units' => 5,
        ]);
        WirdLog::create([
            'user_id' => $user->id,
            'wird_id' => $adhkarWird->id,
            'log_date' => $yesterdayStr,
            'actual_units' => 1,
        ]);

        // 5 days ago: user searched a blocked/research site -> temptation_warning (orange)
        $this->postJson('/api/v1/protection/events', [
            'event_type' => 'blocked_search',
            'target' => 'example-research-site.com',
            'category' => 'research_site',
            'was_blocked' => true,
            'event_date' => $fiveDaysAgoStr,
        ])->assertStatus(201);

        $res = $this->getJson('/api/v1/analytics/dashboard');
        $res->assertStatus(200)
            ->assertJsonPath('status', true)
            ->assertJsonPath('data.today.wirds_total', 2)
            ->assertJsonPath('data.today.wirds_completed', 1)
            ->assertJsonCount(1, 'data.today.completed_wirds')
            ->assertJsonCount(1, 'data.today.pending_wirds')
            ->assertJsonPath('data.today.completed_wirds.0.title', 'ورد القرآن الكريم')
            ->assertJsonPath('data.today.pending_wirds.0.title', 'أذكار الصباح والمساء')
            ->assertJsonCount(30, 'data.thirty_day_report.days')
            ->assertJsonPath('data.thirty_day_report.analysis.total_days', 30)
            ->assertJsonPath('data.thirty_day_report.analysis.goal_met_days', 1)
            ->assertJsonPath('data.thirty_day_report.analysis.warning_days', 1)
            ->assertJsonPath('data.thirty_day_report.analysis.total_protection_events', 1);

        $days = collect($res->json('data.thirty_day_report.days'));
        $warningDay = $days->firstWhere('date', $fiveDaysAgoStr);
        $this->assertNotNull($warningDay);
        $this->assertEquals('temptation_warning', $warningDay['status']);
        $this->assertEquals(['example-research-site.com'], $warningDay['protection_targets']);

        $yesterday = $days->firstWhere('date', $yesterdayStr);
        $this->assertNotNull($yesterday);
        $this->assertEquals('goal_met', $yesterday['status']);
    }
}
