<?php

namespace Tests\Feature;

use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class KhatmahApiTest extends TestCase
{
    use RefreshDatabase;

    public function test_can_get_or_create_default_khatmah(): void
    {
        $response = $this->getJson('/api/v1/khatmahs/current');

        $response->assertStatus(200)
            ->assertJsonPath('status', true)
            ->assertJsonPath('data.target_days', 30)
            ->assertJsonPath('data.daily_target_pages', 21) // ceil(604/30) = 21
            ->assertJsonPath('data.current_page', 1);
    }

    public function test_can_get_all_khatmahs(): void
    {
        $response = $this->getJson('/api/v1/khatmahs');

        $response->assertStatus(200)
            ->assertJsonPath('status', true)
            ->assertJsonCount(1, 'data');
    }

    public function test_can_create_custom_khatmah(): void
    {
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

    public function test_can_activate_and_delete_khatmah(): void
    {
        // Create first khatmah
        $first = $this->postJson('/api/v1/khatmahs', [
            'title' => 'الختمة الأولى',
            'target_days' => 30,
            'start_page' => 1,
        ])->json('data.id');

        // Create second khatmah (which deactivates first)
        $second = $this->postJson('/api/v1/khatmahs', [
            'title' => 'الختمة الثانية',
            'target_days' => 15,
            'start_page' => 1,
        ])->json('data.id');

        // Activate first again
        $activateResponse = $this->postJson("/api/v1/khatmahs/{$first}/activate");
        $activateResponse->assertStatus(200)
            ->assertJsonPath('data.id', $first)
            ->assertJsonPath('data.is_completed', false);

        // Delete second
        $deleteResponse = $this->deleteJson("/api/v1/khatmahs/{$second}");
        $deleteResponse->assertStatus(200)
            ->assertJsonPath('status', true);
    }
}
