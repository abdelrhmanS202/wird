<?php

namespace Tests\Feature;

use App\Models\HifzPlan;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class HifzApiTest extends TestCase
{
    use RefreshDatabase;

    public function test_unauthenticated_cannot_access_hifz(): void
    {
        $response = $this->getJson('/api/v1/hifz/plans');
        $response->assertStatus(401);
    }

    public function test_fresh_user_without_plans_gets_default_plan_without_crashing(): void
    {
        $user = User::factory()->create();
        Sanctum::actingAs($user);

        $response = $this->getJson('/api/v1/hifz/plans');
        $response->assertStatus(200)
            ->assertJsonPath('status', true)
            ->assertJsonPath('data.0.surah_name', 'الفاتحة')
            ->assertJsonPath('data.0.target_repeats', 5);
    }

    public function test_can_create_and_list_hifz_plans(): void
    {
        $user = User::factory()->create();
        Sanctum::actingAs($user);

        $response = $this->postJson('/api/v1/hifz/plans', [
            'surah_number' => 2,
            'surah_name' => 'البقرة',
            'start_ayah' => 1,
            'end_ayah' => 5,
            'target_repeats' => 10,
        ]);

        $response->assertStatus(201)
            ->assertJsonPath('status', true)
            ->assertJsonPath('data.surah_name', 'البقرة')
            ->assertJsonPath('data.target_repeats', 10);

        $list = $this->getJson('/api/v1/hifz/plans');
        $list->assertStatus(200)
            ->assertJsonCount(1, 'data');
    }

    public function test_record_session_updates_progress_and_status(): void
    {
        $user = User::factory()->create();
        Sanctum::actingAs($user);

        $plan = HifzPlan::create([
            'user_id' => $user->id,
            'title' => 'حفظ آية الكرسي',
            'surah_number' => 2,
            'surah_name' => 'البقرة',
            'start_ayah' => 255,
            'end_ayah' => 255,
            'target_repeats' => 5,
            'completed_repeats' => 4,
            'is_active' => true,
            'status' => 'in_progress',
        ]);

        // Complete the last repetition with test score 90 (>= 85)
        $response = $this->postJson('/api/v1/hifz/sessions', [
            'hifz_plan_id' => $plan->id,
            'session_type' => 'self_test',
            'repetitions_completed' => 1,
            'duration_seconds' => 120,
            'test_score' => 90,
        ]);

        $response->assertStatus(200)
            ->assertJsonPath('status', true)
            ->assertJsonPath('data.plan.status', 'completed');
    }

    public function test_user_cannot_record_session_on_other_users_plan(): void
    {
        $user1 = User::factory()->create();
        $user2 = User::factory()->create();

        $planUser2 = HifzPlan::create([
            'user_id' => $user2->id,
            'title' => 'خطة المستخدم الثاني',
            'surah_number' => 18,
            'surah_name' => 'الكهف',
            'start_ayah' => 1,
            'end_ayah' => 10,
            'target_repeats' => 5,
            'completed_repeats' => 0,
            'is_active' => true,
        ]);

        Sanctum::actingAs($user1);

        $response = $this->postJson('/api/v1/hifz/sessions', [
            'hifz_plan_id' => $planUser2->id,
            'session_type' => 'sheikh_listening',
            'repetitions_completed' => 1,
        ]);

        $response->assertStatus(404);
    }
}
