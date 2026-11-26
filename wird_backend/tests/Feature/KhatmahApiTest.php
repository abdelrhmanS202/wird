<?php

namespace Tests\Feature;

use App\Models\Khatmah;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class KhatmahApiTest extends TestCase
{
    use RefreshDatabase;

    public function test_unauthenticated_cannot_access_khatmahs(): void
    {
        $response = $this->getJson('/api/v1/khatmahs');
        $response->assertStatus(401);
    }

    public function test_can_get_or_create_default_khatmah(): void
    {
        $user = User::factory()->create();
        Sanctum::actingAs($user);

        $response = $this->getJson('/api/v1/khatmahs/current');

        $response->assertStatus(200)
            ->assertJsonPath('status', true)
            ->assertJsonPath('data.target_days', 30)
            ->assertJsonPath('data.daily_target_pages', 21) // ceil(604/30) = 21
            ->assertJsonPath('data.current_page', 1)
            ->assertJsonPath('data.is_active', true)
            ->assertJsonPath('data.is_completed', false);
    }

    public function test_can_get_all_khatmahs(): void
    {
        $user = User::factory()->create();
        Sanctum::actingAs($user);

        $response = $this->getJson('/api/v1/khatmahs');

        $response->assertStatus(200)
            ->assertJsonPath('status', true)
            ->assertJsonCount(1, 'data');
    }

    public function test_can_create_custom_khatmah(): void
    {
        $user = User::factory()->create();
        Sanctum::actingAs($user);

        $response = $this->postJson('/api/v1/khatmahs', [
            'title' => 'ختمة شهرين مباركة',
            'target_days' => 60,
            'start_page' => 1,
        ]);

        $response->assertStatus(201)
            ->assertJsonPath('status', true)
            ->assertJsonPath('data.title', 'ختمة شهرين مباركة')
            ->assertJsonPath('data.target_days', 60)
            ->assertJsonPath('data.daily_target_pages', 11); // ceil(604/60) = 11
    }

    public function test_can_log_progress_and_earn_bonus(): void
    {
        $user = User::factory()->create();
        Sanctum::actingAs($user);

        // Target is 21 pages (1 to 21). Let's read from page 1 to 30 (9 pages bonus!)
        $response = $this->postJson('/api/v1/khatmahs/progress', [
            'from_page' => 1,
            'to_page' => 30,
        ]);

        $response->assertStatus(200)
            ->assertJsonPath('status', true)
            ->assertJsonPath('bonus_pages', 9)
            ->assertJsonPath('data.current_page', 31); // next day starts from 31
    }

    public function test_can_activate_and_delete_khatmah_without_corrupting_completion_status(): void
    {
        $user = User::factory()->create();
        Sanctum::actingAs($user);

        // Create first khatmah
        $first = $this->postJson('/api/v1/khatmahs', [
            'title' => 'الختمة الأولى',
            'target_days' => 30,
            'start_page' => 1,
        ])->json('data.id');

        // Create second khatmah (which deactivates first, but DOES NOT mark it completed!)
        $second = $this->postJson('/api/v1/khatmahs', [
            'title' => 'الختمة الثانية',
            'target_days' => 15,
            'start_page' => 1,
        ])->json('data.id');

        // First khatmah should be is_active = false, is_completed = false
        $firstModel = Khatmah::find($first);
        $this->assertFalse((bool) $firstModel->is_active);
        $this->assertFalse((bool) $firstModel->is_completed);

        // Activate first again
        $activateResponse = $this->postJson("/api/v1/khatmahs/{$first}/activate");
        $activateResponse->assertStatus(200)
            ->assertJsonPath('data.id', $first)
            ->assertJsonPath('data.is_active', true)
            ->assertJsonPath('data.is_completed', false);

        // Delete second
        $deleteResponse = $this->deleteJson("/api/v1/khatmahs/{$second}");
        $deleteResponse->assertStatus(200)
            ->assertJsonPath('status', true);
    }

    public function test_user_cannot_activate_or_delete_other_users_khatmah(): void
    {
        $user1 = User::factory()->create();
        $user2 = User::factory()->create();

        $khatmahUser2 = Khatmah::create([
            'user_id' => $user2->id,
            'title' => 'ختمة المستخدم الثاني',
            'target_days' => 30,
            'start_page' => 1,
            'current_page' => 1,
            'daily_target_pages' => 20,
            'start_date' => now(),
            'expected_end_date' => now()->addDays(30),
            'is_completed' => false,
            'is_active' => true,
        ]);

        Sanctum::actingAs($user1);

        // User1 attempts to delete User2's khatmah
        $this->deleteJson("/api/v1/khatmahs/{$khatmahUser2->id}")
            ->assertStatus(404);

        // User1 attempts to activate User2's khatmah
        $this->postJson("/api/v1/khatmahs/{$khatmahUser2->id}/activate")
            ->assertStatus(404);
    }

    public function test_completed_khatmah_returns_100_percent_progress_and_zero_remaining(): void
    {
        $user = User::factory()->create();
        Sanctum::actingAs($user);

        $khatmah = Khatmah::create([
            'user_id' => $user->id,
            'title' => 'ختمة منتهية',
            'target_days' => 30,
            'start_page' => 1,
            'current_page' => 604,
            'daily_target_pages' => 20,
            'start_date' => now()->subDays(30),
            'expected_end_date' => now(),
            'is_completed' => true,
            'is_active' => false,
        ]);

        $response = $this->getJson('/api/v1/khatmahs');
        $response->assertStatus(200)
            ->assertJsonPath('data.0.progress_percentage', 100)
            ->assertJsonPath('data.0.remaining_pages', 0)
            ->assertJsonPath('data.0.is_completed', true);
    }
}
