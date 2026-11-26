<?php

namespace Tests\Feature;

use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\Http;
use Tests\TestCase;

class SecurityHardeningTest extends TestCase
{
    use RefreshDatabase;

    public function test_registration_requires_minimum_eight_character_password(): void
    {
        $response = $this->postJson('/api/v1/auth/register', [
            'name' => 'اختبار الأمان',
            'email' => 'sec@example.com',
            'password' => '123456', // only 6 characters, should fail
        ]);

        $response->assertStatus(422)
            ->assertJsonValidationErrors(['password']);
    }

    public function test_google_login_rejects_untrusted_audience(): void
    {
        config(['services.google.client_id' => 'wird-official-client-id.apps.googleusercontent.com']);

        // Mock Google tokeninfo returning a valid token but issued for a different app!
        Http::fake([
            'https://oauth2.googleapis.com/tokeninfo*' => Http::response([
                'email' => 'victim@example.com',
                'email_verified' => 'true',
                'aud' => 'attacker-malicious-app-id.apps.googleusercontent.com', // Wrong Audience!
                'name' => 'Victim User',
            ], 200),
        ]);

        $response = $this->postJson('/api/v1/auth/google', [
            'id_token' => 'attacker_token_for_different_app',
        ]);

        $response->assertStatus(401)
            ->assertJsonPath('status', false)
            ->assertJsonPath('message', 'رمز التحقق غير مخصص لهذا التطبيق');
    }

    public function test_google_login_rejects_unverified_email(): void
    {
        config(['services.google.client_id' => 'wird-official-client-id.apps.googleusercontent.com']);

        Http::fake([
            'https://oauth2.googleapis.com/tokeninfo*' => Http::response([
                'email' => 'unverified@example.com',
                'email_verified' => 'false',
                'aud' => 'wird-official-client-id.apps.googleusercontent.com',
            ], 200),
        ]);

        $response = $this->postJson('/api/v1/auth/google', [
            'id_token' => 'some_token',
        ]);

        $response->assertStatus(401)
            ->assertJsonPath('status', false)
            ->assertJsonPath('message', 'البريد الإلكتروني لحساب جوجل غير مؤكد');
    }
}
