<?php

namespace Tests\Feature;

use App\Models\User;
use App\Models\Wird;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class AuthAndWirdsApiTest extends TestCase
{
    use RefreshDatabase;

    public function test_user_can_register_and_receive_token(): void
    {
        $response = $this->postJson('/api/v1/auth/register', [
            'name' => 'محمد أحمد',
            'email' => 'mohamed@example.com',
            'password' => 'secret123',
        ]);

        $response->assertStatus(201)
            ->assertJsonPath('status', true)
            ->assertJsonStructure(['data' => ['user', 'token']]);
    }

    public function test_user_can_login_with_google(): void
    {
        $response = $this->postJson('/api/v1/auth/google', [
            'name' => 'أحمد علي',
            'email' => 'ahmed.google@example.com',
        ]);

        $response->assertStatus(200)
            ->assertJsonPath('status', true)
            ->assertJsonStructure(['data' => ['user', 'token']]);
    }

    public function test_can_create_and_list_wirds(): void
    {
        $user = User::factory()->create();

        $createResponse = $this->postJson('/api/v1/wirds', [
            'title' => 'ورد سيرة النبي ﷺ',
            'type' => 'youtube',
            'target_units' => 1,
            'unit_label' => 'فيديو',
        ]);

        $createResponse->assertStatus(201)
            ->assertJsonPath('status', true)
            ->assertJsonPath('data.title', 'ورد سيرة النبي ﷺ');

        $listResponse = $this->getJson('/api/v1/wirds');
        $listResponse->assertStatus(200)
            ->assertJsonCount(1, 'data');
    }
}
